shader_type spatial;
render_mode unshaded, cull_back;
#include "res://mithila/space/promise/dermis.gdshaderinc"
#include "res://mithila/space/promise/reflection.gdshaderinc"

uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D visibility : filter_linear_mipmap, repeat_disable;

uniform vec3 corneal_centre = vec3(.031,.090,.097);
uniform float eye_radius_scale = 1.;
uniform vec3 iris_tint = vec3(1.);
uniform float maturity = .0;
uniform bool videha = false;
uniform bool princess = false;
uniform bool court_portrait = false;
uniform vec3 collar_pigment = vec3(0.);
#include "res://mithila/space/kosala/lineage.gdshaderinc"
varying vec3 head_position;
varying vec3 point;
varying vec3 view_direction;
varying vec3 macro_normal;
varying vec3 tangent_axis;
varying vec3 bi_axis;

// In WebGL combine the active morphs on each vertex directly. The packed
// stream uses an offset and record count in UV2. Desktop uses native shapes.
uniform bool has_expressions = false;
uniform highp sampler2D expression_rows : filter_nearest, repeat_disable;
uniform float speech_weights[28];
uniform highp float expression_factor = 1.0;

void vertex() {
	if(has_expressions) {
		int first = int(UV2.x);
		int count = int(UV2.y);
		float parity = sign(dot(cross(NORMAL,TANGENT),BINORMAL));
		vec3 rest_tangent = TANGENT;
		for(int j=0; j<count; j++) {
			int coord = first + j;
			ivec2 at = ivec2((coord & 255)*3,coord >> 8);
			vec4 delta = texelFetch(expression_rows,at,0);
			highp float blend = speech_weights[clamp(int(delta.w),0,27)] * expression_factor;
			vec4 axis = texelFetch(expression_rows,at+ivec2(1,0),0);
			VERTEX += blend*delta.xyz;
			vec4 bend = texelFetch(expression_rows,at+ivec2(2,0),0);
			NORMAL += blend*bend.xyz;
			TANGENT += blend*(axis.xyz + rest_tangent*bend.w);
			parity += blend*axis.w;
		}
		NORMAL = normalize(NORMAL);
		TANGENT = normalize(TANGENT);
		BINORMAL = cross(NORMAL,TANGENT)*sign(parity);
	}
	head_position = VERTEX;
	if(sculpted){
		VERTEX=facial_structure(VERTEX);
		// Carry the smooth normals with the re-sculpted planes in both
		// native blend shapes and the sparse Web speech stream. Evaluate
		// the two local derivatives only on the affected portrait heads.
		if(archer!=0 || princess || court_portrait){
			vec3 tu=facial_structure(head_position+.00062*TANGENT)-VERTEX;
			vec3 tv=facial_structure(head_position+.00062*BINORMAL)-VERTEX;
			vec3 plane=cross(tu,tv);
			if(dot(plane,plane)>1.e-15){
				NORMAL=normalize(plane)*sign(dot(plane,NORMAL));
				TANGENT=normalize(tu);
				BINORMAL=normalize(tv-dot(TANGENT,tv)*TANGENT);
			}
		}
	}
	point = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	view_direction = CAMERA_POSITION_WORLD-point;
	macro_normal = MODEL_NORMAL_MATRIX*NORMAL;
	illumination=actor_light(point,normalize(macro_normal),1.-smoothstep(-.026,.003,VERTEX.y));
	tangent_axis = MODEL_NORMAL_MATRIX*TANGENT;
	bi_axis = MODEL_NORMAL_MATRIX*BINORMAL;
}

// The iris moves with the gaze morph. The tear film reflects a window
// in world space and stays separate from the rotating iris texture.
vec3 eye_colour(vec2 uv, vec3 eye, vec3 light, vec3 cornea, vec3 contact, mat3 to_head) {
	vec2 q = (uv-vec2(.26355,.9324))/vec2(.05628,.05710);
	float r = length(q)*eye_radius_scale;
	float aa = clamp(fwidth(r),.009,.11);
	float angle = atan(q.y,q.x);
	// Two rings of pigment with the folds radiating from the pupil.
	float fold = angle*36.+3.2*sin(angle*9.)+r*8.;
	float fibres = .037*sin(fold)+.024*sin(angle*59.-r*11.+.43*sin(fold));
	fibres *= 1.-smoothstep(.018,.049,aa);
	vec3 iris = mix(vec3(.076,.041,.028),vec3(.315,.172,.075),smoothstep(-.087,.216,q.y));
	iris += vec3(.066,.027,.008)*(1.-smoothstep(.006,.051,abs(r-.216)));
	iris += vec3(1.,.714,.354)*fibres;
	// Broken amber fibres under the limbal ring. Fade the highest frequencies
	// before a wide shot turns them into moving pixel noise.
	float arc=smoothstep(.14,.25,r)*(1.-smoothstep(.28,.35,r));
	float mottling=sin(angle*13.+2.*sin(angle*3.))*sin(angle*8.+r*16.);
	iris+=vec3(.087,.054,.028)*arc*(.63+.34*mottling)*sat(.45+q.y*2.);
	iris=mix(iris,vec3(.046,.029,.021),smoothstep(.262,.353,r));
	iris = mix(vec3(.027,.017,.014),iris,smoothstep(.165-aa,.17+aa,r));
	float height = head_position.y-corneal_centre.y;
	float lid = smoothstep(-.005,.006,height);
	if(videha)lid*=.86;
	float corners = smoothstep(.004,.0165,abs(abs(head_position.x)-corneal_centre.x));
	float duct = 1.-smoothstep(.012,.025,abs(head_position.x));
	vec3 white = mix(vec3(.555,.491,.439),vec3(.768,.715,.661),1.-smoothstep(.22,.762,r));
	white = mix(white,vec3(.507,.263,.201),duct*.79);
	white *= (1.-.497*lid)*mix(1.,.707,corners);
	if (!videha) {
		iris*=iris_tint;
		// Keep the pupil deep in shadow, with warmer brown returning on
		// the lower iris. The sclera darkens toward the corners of the eye.
		float lower=smoothstep(-.04,.326,q.y);
		iris+=vec3(.119,.064,.021)*arc*lower*(.638+.362*mottling);
		float amber=(1.-.67*corners)*(1.-lid);
		white+=vec3(.051,.065,.081)*amber;
		white*=1.-vec3(.083,.109,.117)*maturity;
	}
	vec3 c = mix(iris,white,smoothstep(.344-aa,.367+aa,r));
	c *= 1.-.25*smoothstep(.0015,.0065,height);
	vec3 reflect_dir = reflect(-eye,cornea);
	float dome = smoothstep(.08,.57,reflect_dir.y);
	float glint = smoothstep(.977,.999,dot(reflect_dir,light));
	float soft = pow(sat(dot(reflect_dir,normalize(eye+vec3(-.28,.19,.07)))),77.);
	// A broad source on the camera side remains visible behind the upper lid
	// even when the sun passes behind the performer. Project onto the cornea.
	vec3 local_eye = normalize(to_head*eye);
	vec3 local_light = normalize(to_head*light);
	vec2 centre = vec2(.064,-.027) + vec2(1.,-1.)*(.123*local_eye.xy+.061*local_light.xy);
	float spec_r = length((q-centre)*vec2(1.,1.38));
	float window = 1.-smoothstep(.019,.047+aa*.38,spec_r);
	float second = 1.-smoothstep(.007,.021+aa*.29,length(q-centre-vec2(-.095,.013)));
	c *= contact;
	vec3 reflected=nearby_light(reflect_dir);
	float fresnel=.052+.21*pow(1.-sat(dot(cornea,eye)),3.);
	float moisture=1.-.69*lid;
	c += (.059*vec3(.68,.83,1.)*dome+reflected*(.071+.122*dome+fresnel))*moisture;
	float tear_band=exp(-35000.*(height+.0038)*(height+.0038));
	float highlight=smoothstep(.40,.99,dot(reflect_dir,normalize(eye+vec3(.11,.291,.0))));
	c+=vec3(.111,.105,.083)*tear_band*highlight*moisture;
	c+=vec3(.98,.941,.869)*(glint*.44+soft*.207+window*.89+second*.33);
	c+=vec3(.134,.084,.036)*arc*sat(q.y*4.2)*(.36+.64*dome);
	if(!videha){
		// Reflected sky sits above a warmer, narrower image of the
		// ground. Its position changes with the eye rather than the UV.
		float horizon=1.-smoothstep(.034,.184,abs(reflect_dir.y-.11));
		float rim=smoothstep(.21,.321,r)*(1.-smoothstep(.34,.41,r));
		c*=1.-.257*rim*moisture;
		c+=vec3(.042,.058,.079)*horizon*moisture*(.5+.5*dome);
		c+=vec3(1.,.869,.671)*(.167*window+.185*second);
		if(wedding_fire){
			vec3 torch=normalize(wick_at(point,TIME));
			float ember=pow(sat(dot(reflect_dir,torch)),71.);
			c+=vec3(.846,.455,.137)*ember*moisture*flutter(TIME);
		}
	}
	return c;
}

// The Vaidehi chart is expressed in iris radii. The iris rides the moving
// corneal mesh, while the reflections follow the view and the light.
vec3 vaidehi_eye(vec2 uv, vec3 v, vec3 source, vec3 contact, mat3 to_head) {
	vec2 q=(uv-vec2(.26355,.9324))/vec2(.01746,.02077);
	float r=length(q);
	float edge=clamp(fwidth(r),.019,.23);
	float phi=atan(q.y,q.x);
	float arcs=sin(97.*phi+4.5*r)+cos(61.*phi-7.*r)+sin(35.*phi+17.*r);
	float radial=1.-smoothstep(.053,.18,edge);
	float amber=exp(-13.*(r-.72)*(r-.72))*sat(.48+.56*q.y+.079*arcs*radial);
	vec3 iris=mix(vec3(.108,.048,.042),vec3(.461,.226,.117),amber);
	iris=mix(iris,vec3(.067,.029,.029),smoothstep(.805,.954,r));
	iris=mix(vec3(.023,.013,.021),iris,smoothstep(.442-edge*.51,.509+edge*.51,r));

	// Shade the sclera under both lid margins and warm the two canthi.
	float x=(abs(head_position.x)-.0315)/.0155;
	float y=head_position.y-corneal_centre.y;
	float high=smoothstep(-.002,.004,y-.00125*x);
	float corner=smoothstep(.49,1.,abs(x));
	float duct=1.-smoothstep(-1.,-.63,x);
	vec3 white=mix(vec3(.721,.667,.643),vec3(.502,.307,.265),.79*corner+.21*duct);
	white*=1.-.285*high-.12*corner;
	vec3 c=mix(iris,white,smoothstep(.952-edge*.48,1.012+edge*.48,r))*contact;
	c*=1.-.19*high;

	// The broad reflection of the sky ends at the limbal ring. Two small
	// reflected highlights remain defined even in the shadow of the veil.
	vec3 view_local=normalize(to_head*v);
	vec3 key_local=normalize(to_head*source);
	vec2 spot=vec2(-.27,-.255)+vec2(1.,-1.)*(.30*view_local.xy+.093*key_local.xy);
	float ring=1.-smoothstep(.84,1.05,r);
	vec2 aperture=q-spot;
	float window=1.-smoothstep(.056,.148+.34*edge,length(aperture*vec2(.88,1.17)));
	float sparkle=1.-smoothstep(.019,.065+.30*edge,length(aperture-vec2(.22,.014)));
	float sky=exp(-5.*dot(aperture,aperture));
	c+=vec3(.122,.144,.183)*sky*ring;
	c+=vec3(.039,.056,.077)*ring*smoothstep(.18,.72,-q.y);
	c+=vec3(.912,.94,.992)*(.86*window+.44*sparkle)*(1.-.39*high);
	vec2 floor_ray=q-vec2(-spot.x,.57);
	c+=mix(vec3(.128,.106,.086),vec3(.232,.131,.046),sunset)*exp(-17.*dot(floor_ray,floor_ray))*ring;
	return c;
}

void fragment() {
	vec3 paint = texture(pigment, UV).rgb;
	if(collar_pigment.r>.0){
		paint=mix(collar_pigment,paint,smoothstep(.02,.98,COLOR.r));
	}
	if(neck_tone.r>.0) {
		float neck = (1.-smoothstep(-.012,.009,head_position.y))*(1.-smoothstep(.056,.078,head_position.z));
		if(videha) {
			// The braided hair ends behind the ears. Blend out the old nape
			// pigment below the lobes and return a little light under the lids.
			vec3 h = head_position;
			if(princess)h.y-=.002;
			float side = smoothstep(.034,.049,abs(h.x))*(1.-smoothstep(.017,.044,h.z));
			neck = max(neck,side*(1.-smoothstep(.013,.031,h.y)));
			vec3 lower = vec3(abs(h.x)-.029,h.y-.068,h.z-.084)/vec3(.022,.010,.022);
			float soft = 1.-smoothstep(.17,1.24,length(lower));
			paint = mix(paint,mix(neck_tone,vec3(.68,.365,.233),.44),.228*soft);
		}
		paint = mix(paint,neck_tone,neck);
	}
	vec3 v = normalize(view_direction);
	vec3 n = normalize(macro_normal);
	vec3 p = head_position;
	float lip_film = 0.;
	float soften_plane = 0.;
	float lower_lid = 0.;
	if(princess){
		// Vaidehi has her own cylindrical skin atlas, including pigment on
		// the moving lips, the brow filaments and the vermilion mark.
		float lip_u=abs(UV.x-.5);
		float lower=(UV.y-.6865)/.010;
		float upper=(UV.y-.655)/.007;
		lip_film=(exp(-lower*lower)+.27*exp(-upper*upper))*(1.-smoothstep(.066,.15,lip_u));
		vec2 lid=vec2((abs(p.x)-.0315)/.016,(p.y-.085)/.006);
		lower_lid=exp(-dot(lid,lid))*smoothstep(.06,.09,p.z);
	} else if(videha){
		// Work in the original complexion chart. Lip colour travels with the
		// mouth during consonants and stays off the teeth and mouth lining.
		vec2 lip_uv=vec2(abs(UV.x-.5),UV.y);
		float u=clamp(lip_uv.x/.05,0.,1.);
		// Keep the pigment on the moving lids, brows and lips. In between,
		// reduce the baked crease in the old theatrical complexion map.
		float under=UV.y+.008*smoothstep(.037,.115,lip_uv.x);
		float below_eye=smoothstep(.289,.312,under)*(1.-smoothstep(.345,.392,under));
		float above_eye=smoothstep(.242,.255,UV.y)*(1.-smoothstep(.259,.275,UV.y));
		float cheek_plane=smoothstep(.013,.043,lip_uv.x)*(1.-smoothstep(.105,.167,lip_uv.x));
		float base=cheek_plane*(below_eye+.57*above_eye);
		float jaw=(1.-smoothstep(.400,.446,abs(UV.y)))*smoothstep(.367,.395,UV.y);
		base=max(base,jaw*smoothstep(.04,.06,lip_uv.x)*(1.-smoothstep(.089,.12,lip_uv.x)));
		soften_plane=base*(1.-.85*expression_lines.x);
		vec3 soft_tone=neck_tone*vec3(1.045,1.036,1.039);
		vec3 pigment_average=textureLod(pigment,UV,3.).rgb;
		paint=mix(paint,mix(pigment_average,soft_tone,.54),.59*soften_plane);
		float bow=.389+.016*u*u-.003*exp(-pow(abs(u-.231)*6.,2.));
		float edge=.424-.018*u*u;
		float colour=smoothstep(bow-.004,bow+.003,lip_uv.y)*(1.-smoothstep(edge-.004,edge+.005,lip_uv.y));
		colour*=1.-smoothstep(.039,.053,lip_uv.x);
		vec3 rouge=vec3(1.146,.754,.817);
		paint=mix(paint,paint*rouge,colour*(.684-.294*expression_lines.x));
		lip_film=colour*smoothstep(.401,.409,lip_uv.y)*(1.-smoothstep(.417,.424,lip_uv.y));
		// Let a little light return from the cheek into the lower lid.
		// Keep the lash roots dark at either end of the eye.
		vec2 lid=(vec2(lip_uv.x,under)-vec2(.066,.314))/vec2(.047,.030);
		lower_lid=exp(-dot(lid,lid))*smoothstep(.285,.302,under);
		lower_lid*=.81-.59*expression_lines.x;
		paint=mix(paint,neck_tone*vec3(1.037,.982,.961),(.476)*lower_lid);
		// A tapered shadow under the individual brow hairs. UV space keeps
		// it registered to the skin when the brow follows the question.
		float arc_x=clamp((lip_uv.x-.024)/.107,0.,1.);
		float ridge=.248-.0123*sin(arc_x*3.4)+.007*pow(arc_x,5.);
		ridge-=.0014*smoothstep(.498,.502,UV.x);
		float radius=.0057*(1.-.68*smoothstep(.42,.99,arc_x));
		float brow=1.-smoothstep(.22,1.21,abs(UV.y-ridge)/radius);
		brow*=smoothstep(.024,.037,lip_uv.x)*(1.-smoothstep(.102,.132,lip_uv.x));
		paint=mix(paint,vec3(.121,.057,.048),(.52)*brow);
		// Resolve the vermilion disc on the same UV chart, even at a
		// distance where the original pigment spans only a few pixels.
		vec2 mark_centre=vec2(.5,.2338);
		vec2 kumkum=(UV-mark_centre)/(vec2(.0051,.0059)*(.85+expression_lines.x*.31));
		float dot_radius=length(kumkum);
		float softness=clamp(fwidth(dot_radius),.12,.57);
		vec3 vermilion=mix(vec3(.659,.091,.054),vec3(.43,.032,.018),smoothstep(.23,1.,dot_radius));
		paint=mix(paint,vermilion,1.-smoothstep(1.-softness,1.+softness,dot_radius));
		vec2 cheeks=vec2(abs(p.x)-.041,p.y-.059)/vec2(.031,.024);
		paint*=1.+vec3(.019,-.015,.005)*exp(-dot(cheeks,cheeks))*smoothstep(.061,.094,p.z);
	}
	vec3 transfer = (texture(visibility,UV).rgb-vec3(.50196))*2.008;
	float access = sat(length(transfer));
	float join = 1.-smoothstep(-.008,.018,p.y);
	access = mix(access,.90,join);
	if(archer!=0 && join>.0 && occluders[1].w>.0) {
		access*=mix(1.,throat_light(point,n),join);
	}
	vec3 world_bent = mat3(MODEL_MATRIX)*transfer;
	vec3 bent = normalize(mix(n,world_bent/max(length(world_bent),.001),.83*smoothstep(.06,.52,access)*(1.-join)));
	vec2 grain = texture(relief,UV).rg*2.-1.;
	vec3 detail = texture(pores,UV*6.748).rgb-.5;
	if(sculpted)paint=finish_complexion(paint,p,detail.z);
	vec2 slope = .576*grain+.865*detail.xy;
	if(!videha){
		// The orbital rim is lit indirectly by the cheek. Keep a thin
		// shadow under the lashes and a softer transition to the cheek.
		vec2 center=vec2(abs(p.x)-corneal_centre.x,p.y-corneal_centre.y);
		vec2 ring=(center+vec2(.0,.010))/vec2(.024,.012);
		float eye_area=exp(-dot(ring,ring))*smoothstep(.043,.081,p.z);
		float fade=eye_area*(1.-.54*maturity);
		access=mix(access,max(.813,access),.571*fade);
		slope*=.794+.133*maturity-.281*fade;
		vec3 cheeks=normalize(mat3(MODEL_MATRIX)*vec3(p.x*6.2,.067,1.));
		bent=normalize(mix(bent,cheeks,.159*fade));
		vec3 earth=paint*vec3(1.057,1.086,1.057)+vec3(.027,.015,.011);
		paint=mix(paint,earth,.68*fade);
	}
	if(archer!=0){
		// Brow hairs curve up from the root, then out toward the temple.
		// Keep their shadows in the moving face chart. At gameplay sizes
		// the filtered brow resolves to a single tapered stroke.
		float u=abs(UV.x-.5);
		float root=smoothstep(.022,.083,u);
		float tail=smoothstep(.083,.118,u);
		float ridge=mix(.247,.2394,root)+.0078*tail;
		float half_width=mix(.0091,.0043,tail)*(archer==1?1.:.895);
		float across=(UV.y-ridge)/half_width;
		float ends=smoothstep(.018,.03,u)*(1.-smoothstep(archer==1?.098:.088,archer==1?.127:.106,u));
		float fade=ends*(1.-smoothstep(.61,1.54,abs(across)));
		float phase=(u+.0053*across*(.228+root)+across*across*.00052)*315.;
		float resolve=1.-smoothstep(.143,.627,fwidth(phase));
		float tuft=.5+.5*sin(6.283185*phase);
		float comb=.43+.42*resolve*(tuft-.5)+.11*detail.z;
		vec3 ink=mix(vec3(.074,.042,.033),vec3(.201,.112,.077),comb);
		paint=mix(paint,ink,fade*(.794-.168*comb));
		vec2 zone=vec2((abs(p.x)-.029)/.023,(p.y-.111)/.009);
		float orbit=exp(-dot(zone,zone))*smoothstep(.066,.093,p.z);
		slope.y+=.077*fade*resolve*(tuft-.5);
		bent=normalize(mix(bent,n,.267*orbit+.122*smoothstep(.063,.115,p.z)));
	}
	if(videha){
		// Diffuse return from the lower orbital rim and a warm cheek plane.
		float soften=princess?.55:(.67+.24*expression_lines.x);
		slope*=soften;
		vec2 mid=vec2(abs(p.x)-.039,p.y-.056)/vec2(.026,.018);
		float blush=exp(-dot(mid,mid))*smoothstep(.052,.091,p.z);
		paint*=vec3(1.,1.029,1.049)+vec3(.038,-.005,.013)*blush;
		float sunlit=smoothstep(.028,.19,paint.r)*smoothstep(.045,.092,p.z);
		access=mix(access,max(.69,access),.28*sunlit);
	}
	if(videha){
		vec3 forward=normalize(mat3(MODEL_MATRIX)*vec3(p.x*6.8,.07,1.));
		bent=normalize(mix(bent,forward,.338*soften_plane+.324*lower_lid));
		slope*=1.-.37*soften_plane;
		access=mix(access,.96,.51*soften_plane);
	}
	vec3 normal = normalize(n+tangent_axis*slope.x+bi_axis*slope.y);
	float front = smoothstep(.074,.107,p.z);
	float central = 1.-smoothstep(.012,.033,abs(p.x));
	float lips = (1.-smoothstep(.004,.010,abs(p.y-.026)))*(1.-smoothstep(.019,.030,abs(p.x)))*front;
	float bridge = central*front*smoothstep(.032,.046,p.y);
	float ear = smoothstep(.064,.078,abs(p.x))*(1.-smoothstep(.012,.027,abs(p.z)));
	float cheek = smoothstep(.016,.034,abs(p.x))*(1.-smoothstep(.045,.061,abs(p.x)));
	cheek *= smoothstep(.041,.069,p.y)*(1.-smoothstep(.072,.087,p.y))*front;
	vec3 detail_tone=texture(pores,UV*1.63).rgb-.5;
	float oil=.299+.379*bridge+.60*lips+.242*cheek+.34*detail.z+.226*detail_tone.z;
	// Derive blood flow and the cool tint below the lids in head space.
	// Leave the tilak, vermilion and painted eyes at their chart colours.
	float clear_skin=smoothstep(.066,.26,paint.r-paint.b)*smoothstep(.21,.43,paint.r);
	float nose=exp(-dot(vec2(p.x/.016,(p.y-.055)/.013),vec2(p.x/.016,(p.y-.055)/.013)))*front;
	float under_eye=smoothstep(.024,.036,abs(p.x))*(1.-smoothstep(.041,.064,abs(p.x)))
		*smoothstep(.058,.068,p.y)*(1.-smoothstep(.072,.082,p.y))*front;
	float colour_wash=clear_skin*(.83*cheek+.79*nose+.27*lips+.61*ear);
	paint*=1.+vec3(.061,-.006,.013)*colour_wash*(princess?.51:1.);
	paint*=1.+vec3(-.055,-.021,.039)*under_eye*clear_skin;
	paint+=clear_skin*detail_tone.z*vec3(.031,.013,.006)*smoothstep(.0,.027,p.y);
	// Local highlights above the eyelid flicker gently as the actor turns.
	oil *= smoothstep(.18,.46,paint.r)*(1.-smoothstep(.78,.94,paint.r));
	if(videha){
		// At the skin's shared neck ring both materials use the same
		// pigment, normal and roughness irrespective of costume and age.
		float transition=1.-smoothstep(-.019,.004,head_position.y);
		paint=mix(paint,neck_tone*skin_filter,transition);
		normal=normalize(mix(normal,n,transition));
		// A smooth light falloff between the lid margin and upper cheek.
		normal=normalize(mix(normal,bent,.57*lower_lid));
		if(princess){
			// Diffuse return from the veil and the opposite cheek.
			// Preserve the nostrils, the wet lip and the lash line.
			float side=smoothstep(.018,.04,abs(p.x));
			float face=smoothstep(.025,.096,p.z);
			vec3 mask=vec3(abs(p.x)-.041,p.y-.05,p.z-.085)/vec3(.043,.048,.05);
			float cheek_soft=exp(-dot(mask,mask))*side*clear_skin;
			vec3 round_plane=normalize(mat3(MODEL_MATRIX)*vec3(p.x*9.6,(p.y-.062)*5.4,1.));
			float lower=face*(1.-smoothstep(.014,.025,p.y))*smoothstep(-.006,.005,p.y);
			float strength=.13*cheek_soft+.13*lower;
			// Shape the transition between the lit cheek, the alar
			// groove and the underside of the nose. The holes remain
			// in full contact shade when the cheek lifts.
			vec2 wing=(vec2(abs(UV.x-.5),UV.y)-vec2(.074,.516))/vec2(.052,.043);
			float return_light=exp(-dot(wing,wing))*(1.-smoothstep(.528,.542,UV.y));
			vec3 nose_normal=normalize(mat3(MODEL_MATRIX)*vec3(p.x*21.,.02,1.));
			bent=normalize(mix(bent,nose_normal,.341*return_light));
			normal=normalize(mix(normal,nose_normal,.163*return_light));
			access=mix(access,max(access,.872),.462*return_light);
			vec2 root=vec2((abs(p.x)-.022)/.025,(p.y-.084)/.014);
			float orbital=exp(-dot(root,root))*face;
			bent=normalize(mix(bent,round_plane,.175*orbital));
			access=mix(access,max(.86,access),.34*orbital);
			oil*=1.-.35*cheek_soft-.24*cheek;
			// Keep the specular on the skin below the wet eye highlight.
			oil*=1.-.72*bridge;
			paint*=1.-.056*bridge;
			paint*=mix(vec3(1.),vec3(.962,.978,.946),clear_skin*face);
			bent=normalize(mix(bent,round_plane,strength));
			normal=normalize(mix(normal,round_plane,.61*strength));
			access=mix(access,.935,.53*strength);
		}
		oil=mix(oil*(1.-.61*lower_lid),.354,transition);
	}
	// Use the low-frequency component of the pore atlas for the variation
	// in pigment beneath the sheen. It follows the facial chart while the
	// eyelids, lips and tilak carry their own material response.
	float skin_zone=clear_skin*smoothstep(-.009,.022,p.y)*(1.-lip_film);
	float pigment_field=detail_tone.z+.34*detail.z;
	float fleck=smoothstep(.182,.32,-pigment_field);
	float grain_weight=skin_zone*(princess?.62:1.);
	paint+=grain_weight*(vec3(.065,.031,.018)*pigment_field-vec3(.049,.039,.024)*fleck);
	oil=clamp(oil+skin_zone*(.18*pigment_field-.075*fleck),.0,1.);
	if(archer!=0){
		// Warm the helix, nose and mouth separately from the cool plane
		// over the lower jaw. Preserve the white forehead markings.
		float beard_zone=front*(1.-smoothstep(.036,.071,p.y))*smoothstep(.012,.035,abs(p.x));
		float warmth=.84*nose+.43*ear+.47*cheek;
		paint*=1.+skin_zone*(vec3(.031,-.019,-.019)*warmth+vec3(-.046,-.022,.013)*beard_zone);
		paint*=1.+vec3(.076,-.044,-.016)*lips*clear_skin;
		// The eye socket turns into the bridge below the brow. Keep the
		// cheek diffusion from illuminating the lid crease itself.
		vec2 circle=vec2(abs(p.x)-corneal_centre.x,p.y-corneal_centre.y);
		vec2 edge=(circle+vec2(.0,.009))/vec2(.019,.007);
		float lower_rim=exp(-dot(edge,edge))*front;
		access=mix(access,max(access,.79),.37*lower_rim);
	}
	float fine = dot(normal-n,DAY_KEY);
	paint *= 1.+.23*fine+(videha?.076:.104)*detail.z;
	if(!videha) {
		// Vary the colour and width of the chin and cheek sheen without
		// changing the eyebrows, tilak, lips or the registration at the ear.
		float beard=(1.-smoothstep(.006,.057,p.y))*smoothstep(.021,.052,abs(p.x));
		float jaw=beard*smoothstep(-.006,.016,p.y);
		paint*=1.+clear_skin*(vec3(.017,.024,.015)*cheek+vec3(-.073,-.031,.005)*jaw);
		oil*=1.-.17*maturity+.14*cheek;
		if(neck_tone.r>.0) {
			float match_tone=1.-smoothstep(-.021,.004,p.y);
			paint=mix(paint,neck_tone*skin_filter,match_tone);
			normal=normalize(mix(normal,n,match_tone));
			oil=mix(oil,.354,match_tone);
		}
	}
	if(videha){
		// Broad reflected light above the courtyard floor softens the
		// shadow below the orbital rim, particularly in the evening.
		float socket=smoothstep(.048,.072,p.y)*(1.-smoothstep(.087,.108,p.y))*front;
		access=mix(access,max(.84,access),socket*.61);
	}
	float eyelid=smoothstep(.063,.08,p.y)*(1.-smoothstep(.082,.097,p.y))*cheek;
	float translucent=ear+.26*nose+.21*eyelid+.083*cheek;
	vec3 lit=dermis(paint,n,bent,normal,v,point,access,oil,translucent,TIME,INV_VIEW_MATRIX[0].xyz);
	if(princess){
		// A single broad source above the court and bounced light from the
		// open side. Carry over the actual scene colour, veil occlusion and
		// lamplight from dermis, including their variation through a turn.
		vec3 card=normalize(.73*INV_VIEW_MATRIX[2].xyz-.53*INV_VIEW_MATRIX[0].xyz+vec3(0.,.63,0.));
		vec3 broad=normalize(mix(card,DAY_KEY,.19));
		vec3 h=normalize(v+broad);
		vec3 soft=normalize(mix(n,bent,.39));
		float diffuse=sat(.37+.63*dot(soft,broad));
		float angle=sat(dot(n,v));
		float shadow=mix(.55,1.,smoothstep(.095,.965,access));
		float shade=(.61+.506*diffuse)*shadow;
		vec3 tint=mix(vec3(1.045,1.02,1.012),vec3(.907,.922,1.016),1.-diffuse);
		tint*=mix(vec3(1.),vec3(1.069,.957,.885),sunset);
		vec3 soft_lit=paint*tint*shade;
		float blended=smoothstep(-.009,.034,p.y);
		// The forehead curves under the centre part. Let its reflection
		// spread as it approaches the roots, avoiding a strip of glare.
		float brow=smoothstep(.114,.137,p.y)*smoothstep(.05,.091,p.z);
		float roots=smoothstep(.13,.151,p.y+.15*abs(p.x));
		vec3 colour=mix(lit,soft_lit,.45-.119*sunset+.32*brow);
		colour+=paint*vec3(.051,.049,.043)*(1.-smoothstep(.36,.66,colour.r))*shadow;
		colour*=1.-brow*(.026+.082*roots);
		// A little cool sky in the shadow beyond the cheekbone.
		vec2 malar=vec2(abs(p.x)-.041,p.y-.069)/vec2(.023,.018);
		float blush=exp(-dot(malar,malar))*smoothstep(.050,.093,p.z);
		float temple=smoothstep(.043,.077,abs(p.x))*smoothstep(.027,.087,p.y);
		colour*=1.+vec3(.008,-.009,-.005)*blush;
		colour*=1.-vec3(.094,.079,.074)*temple;
		colour+=vec3(.021,.029,.043)*temple*(1.-diffuse)*shadow;
		// The cupid's bow, the round of the lower lip and the inside edge
		// of the mouth have different responses to light during speech.
		float lu=abs(UV.x-.5);
		float lip=smoothstep(.626,.661,UV.y)*(1.-smoothstep(.702,.731,UV.y))*(1.-smoothstep(.116,.168,lu));
		colour=mix(colour,paint*shade*vec3(1.092,.928,1.017),.27*lip);
		float soft_gloss=pow(sat(dot(normal,h)),49.);
		float moisture=pow(sat(dot(normal,normalize(v+.37*vec3(.18,.65,.22)))),34.);
		colour+=vec3(.156,.111,.094)*lip_film*moisture*(.79+detail.z*.42);
		float oil_mask=clear_skin*(.154+.419*blush+.452*bridge)*(1.-.54*brow);
		colour+=vec3(.102,.081,.068)*soft_gloss*oil_mask*shadow;
		float edge=pow(1.-angle,3.)*clear_skin*shadow;
		colour+=vec3(.039,.028,.022)*edge;
		// Keep the model's existing neck material right at the costume seam.
		lit=mix(lit,colour,blended);
		// The skin under the swept hair should show the colour of the
		// roots where adjacent locks part during a turn.
		float scalp=smoothstep(.109,.128,p.y)*(1.-smoothstep(.036,.074,p.z));
		scalp=max(scalp,smoothstep(.151,.168,p.y));
		lit=mix(lit,vec3(.089,.061,.058)*(.62+.46*diffuse),scalp);
		// The throat has its own UV island. Fade the contact beneath
		// the jaw to zero before the costume seam, even in profile.
		if(UV.x>.0 && UV.x<.19 && UV.y>.88){
			float throat=smoothstep(.906,.965,UV.y);
			float below=1.-smoothstep(.965,.985,UV.y);
			float cover=smoothstep(.894,.933,UV.y)*below;
			vec3 ambient=neck_tone*vec3(.79,.761,.742)*(.76+.21*angle);
			lit=mix(lit,ambient,.175*cover*(1.+throat));
		}
	}
	if(videha && !princess){
		float beauty=smoothstep(-.014,.023,p.y);
		lit+=paint*beauty*vec3(.094,.088,.081)*(.75+.25*sat(dot(n,v)));
		float gleam=pow(sat(dot(normal,normalize(v+vec3(-.27,.41,.63)))),32.);
		lit+=vec3(.138,.101,.083)*gleam*lip_film;
	}
	if (UV.x<-.9) {
		// A narrow patch of reflected light from the lip on the incisal edge.
		// The gum and the unlit back of the arch stay in the mouth's shadow.
		vec3 primary = normalize(mix(DAY_KEY,normalize(wick_at(point,TIME)),sunset));
		float glass = pow(sat(dot(n,normalize(v+primary))),31.);
		vec3 ivory = mix(vec3(.67,.595,.53),vec3(.726,.534,.386),sunset);
		vec3 enamel = mix(vec3(.129,.061,.053),ivory,pow(sat(UV.y),.665));
		enamel *= .692 + .216*sat(dot(n,primary))+.18*sat(dot(n,v));
		if(princess){
			// Warm diffuse light from the lower lip, brightest across
			// the incisal edge and fading back into the sides of the arch.
			float edge=smoothstep(.043,.637,UV.y);
			float mid=1.-smoothstep(.012,.024,abs(head_position.x));
			float upper=smoothstep(-1.402,-1.325,UV.x);
			vec3 ivory_light=mix(vec3(.179,.086,.065),vec3(.924,.829,.711),sqrt(edge));
			float soft_light=.58+.152*sat(dot(n,v))+.137*sat(dot(n,primary));
			soft_light*=.72+.28*edge;
			enamel=mix(enamel,ivory_light*soft_light,(.28+.45*upper)*mid);
		}
		lit = UV.x< -1.72 ? vec3(.138,.052,.043) : enamel + .119*glass*UV.y;
		if(princess && UV.x < -2.5) {
			float pad = UV.y*(.55+.45*sat(dot(n,v)));
			lit = mix(vec3(.131,.043,.036),vec3(.432,.154,.141),pad);
			lit += vec3(.082,.054,.052)*glass*pad;
		}
	} else if (princess && UV.x<-.65) {
		// The pin shares skin morphs while the gold and pearl reflect
		// the court and fire in the same space as her other ornaments.
		vec3 ray=reflect(-v,n);
		vec3 key=normalize(mix(DAY_KEY,normalize(wick_at(point,TIME)),sunset));
		vec3 env=nearby_light(ray);
		float flash=pow(sat(dot(ray,key)),36.);
		float wrap=sat(.54+.46*dot(n,key));
		vec3 gilt=vec3(1.0,.693,.251)*(.18+.63*wrap+.68*env);
		vec3 pearl=vec3(.981,.887,.731)*(.69+.32*wrap)+.12*env;
		lit=mix(gilt,pearl,UV.y)+vec3(1.,.942,.811)*flash*.64;
	} else if (UV.x<-.1) {
		// Actual lid margins, including a narrow meniscus that moves in a blink.
		vec3 lashes = mix(vec3(.204,.112,.078),vec3(.068,.038,.029),UV.y);
		if(princess)lashes*=vec3(.82,.76,.73);
		if(princess && UV.x<-.26 && UV.x>-.30)lashes=mix(vec3(.456,.291,.204),vec3(.058,.029,.022),UV.y);
		float wet = pow(sat(dot(v,n)),5.);
		vec3 tear = mix(vec3(.249,.102,.081),vec3(.582,.393,.285),wet*UV.y);
		float line = sat(dot(normalize(v+DAY_KEY),n));
		tear += vec3(.285,.232,.187)*pow(line,39.)*UV.y;
		lit = UV.x<-.4 ? tear : lashes;
		if (UV.x>-.4 && UV.x<-.306) {
			// Brow filaments rise above the pigment and turn with the ridge.
			vec3 hair = mix(vec3(.274,.157,.099),vec3(.079,.047,.032),UV.y);
			lit = hair*(.76+.51*sat(dot(n,DAY_KEY)))+line*line*vec3(.024,.019,.014);
			if(princess){
				// Match the individual strands to the umber underneath.
				// A glancing hair should not become a black pixel.
				float filament=smoothstep(.011,.019,abs(head_position.x));
				lit=mix(vec3(.286,.184,.131),lit*vec3(.931,.864,.82),.43+.15*filament);
			}
		}
	}
	vec2 eye_zone = abs(UV-vec2(.26355,.9324));
	if (eye_zone.x<.05641 && eye_zone.y<.05753) {
		vec3 orb = head_position-vec3(sign(p.x)*corneal_centre.x,corneal_centre.yz);
		vec3 lens = normalize(mat3(MODEL_MATRIX)*normalize(orb));
		vec3 glow = mix(DAY_KEY,normalize(wick_at(point,TIME)),sunset);
		vec3 white = mix(vec3(.94,.946,.976),vec3(.97,.827,.72),sunset);
		if(princess)lit=vaidehi_eye(UV,v,normalize(glow),white,transpose(mat3(MODEL_MATRIX)));
		else lit=eye_colour(UV,v,normalize(glow),lens,white,transpose(mat3(MODEL_MATRIX)));
	}
	ALBEDO = lit;
}
