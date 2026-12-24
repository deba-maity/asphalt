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
uniform float close_lid = 0.;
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


#include "res://mithila/space/promise/videha_skin.gdshaderinc"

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
    // The pin has its own isolated UV band and moves with the ala.
    if (princess && UV.x<-.65 && UV.x>-.9) {
        VERTEX+=NORMAL*mix(.000137,.000118,sat(UV.y));
    }
    head_position = VERTEX;
	if(sculpted){
		VERTEX=facial_structure(VERTEX);
		// Carry the smooth normals with the re-sculpted planes in both
		// native blend shapes and the sparse Web speech stream. Evaluate
		// the two local derivatives only on the affected portrait heads.
		if(archer!=0 || court_portrait){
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
	illumination=actor_light(point,normalize(macro_normal),1.-smoothstep(-.009,.014,VERTEX.y));
	tangent_axis = MODEL_NORMAL_MATRIX*TANGENT;
	bi_axis = MODEL_NORMAL_MATRIX*BINORMAL;
}

// The iris moves with the gaze morph. The tear film reflects a window
// in world space and stays separate from the rotating iris texture.
// The kit assumes independent iris and sclera maps. Here they share an atlas,
// and the corneal surface follows Sita's active gaze and expression channels.
vec3 mithila_eyes(vec2 q, vec3 axis, vec3 light, vec3 eye, vec3 cornea, vec3 white_light){
    vec2 u=q*vec2(1.405,1.233)/.365;
    float radius=length(u);
    float aa=clamp(fwidth(radius)*.56,.012,.24);
    float limbus=1.-smoothstep(.955-aa,1.047+aa,radius);
    float dome=sqrt(max(.0,1.-sat(radius*radius)));
    vec2 refracted=u-axis.xy*vec2(.068,-.068)*dome;
    float d=length(refracted);
    float theta=atan(refracted.y,refracted.x);
    float pupil=1.-smoothstep(.404-aa,.471+aa,d);
    float chamber=exp2(-76.*(d-.535)*(d-.535));
    float step_angle=clamp(1.-.32*abs(fwidth(theta)),.0,1.);
    float grain=sin(47.*theta+4.31*d+sin(theta*13.))*sin(22.*theta-6.7*d);
    float flake=sin(33.*theta-3.*sin(theta*9.)-d*1.8);
    float spokes=(grain*.72+flake*.28)*step_angle*(1.-pupil);
    vec3 stroma=mix(vec3(.226,.101,.052),vec3(.147,.065,.043),smoothstep(.51,.96,d));
    stroma+=vec3(.078,.054,.031)*(spokes+chamber*.53);
    stroma=mix(stroma,vec3(.071,.044,.032),smoothstep(.849,1.009,radius));
    stroma=mix(stroma,vec3(.022,.014,.012),pupil);
    stroma*=mix(.53,1.116,smoothstep(-.58,.71,u.y));
    stroma+=vec3(.042,.025,.009)*(1.-pupil)*chamber*(.74+.35*spokes);
    // The corner of the eye and the base of the upper lashes occlude the dome.
    float h=(head_position.y-corneal_centre.y);
    float c=abs(head_position.x)-corneal_centre.x;
    float corner=smoothstep(.0045,.017,abs(c));
    float duct=1.-smoothstep(.011,.020,abs(head_position.x));
    float eyelid=smoothstep(-.0056,.005,h+corner*.001);
    vec3 sclera=mix(vec3(.863,.834,.825),vec3(.511,.395,.362),corner);
    sclera=mix(sclera,vec3(.47,.232,.191),duct*.88);
    vec3 colour=mix(sclera*white_light,stroma,limbus);
    colour*=1.-(.328-.144*limbus)*eyelid-(.167+.081*(1.-limbus))*corner;
    float low=exp2(-74.*(u.y-.76)*(u.y-.76));
    colour+=vec3(.064,.029,.012)*low*limbus*(1.-pupil);
    vec3 env=nearby_light(reflect(-eye,cornea));
    colour+=mix(vec3(.015,.012,.01),env*.161,.61)*(.51+.49*eyelid);
    // Large, high window in the open side of the pavilion and smaller reflected oil lamp.
    vec2 box=u-vec2(-.249,wedding_fire?-.196:-.073)-vec2(1.,-1.)*(axis.xy*.216+light.xy*.088);
    vec2 a=vec2(dot(box,vec2(.913,-.406)),dot(box,vec2(.406,.913)));
    vec2 edge=abs(a)-vec2(.136,.119);
    float dist=length(max(vec2(0.),edge))+min(.0,max(edge.x,edge.y));
    float broad=exp(-dot(box,box)*8.);
    float catchlight=1.-smoothstep(-.06-aa*.43,.044+aa*.71,dist-.022+.008*(.951*sin(44.*a.x)+1.08*cos(39.*a.y)));
    float second=1.-smoothstep(.022,.103+aa*.56,length(u-vec2(.479,-.181)));
    float film=exp2(-dot(u-vec2(.1,-.51),u-vec2(.1,-.51))*3.2);
    colour+=vec3(.037,.044,.054)*film;
    colour+=vec3(.88,.906,.946)*(.79*catchlight+.068*broad);
    colour+=vec3(.596,.543,.491)*second*.61;
    float reflected_floor=exp2(-pow(abs(u.y-.744)*7.4,2.))*limbus*(1.-pupil);
    colour+=vec3(.067,.046,.034)*reflected_floor;
    return colour;
}
// Two specular lobes. The wider lobe is a rough dielectric and
// the smaller one is the oil film on the bridge, brow and lower lip.
float sita_ggx(vec3 N,vec3 V,vec3 L,float roughness){
    vec3 H=normalize(V+L);
    float nh=sat(dot(N,H));
    float nv=clamp(dot(N,V),.027,1.);
    float nl=clamp(dot(N,L),.001,1.);
    float squared=roughness*roughness;
    float a2=squared*squared;
    float denom=1.+nh*nh*(a2-1.);
    float distribution=a2/(3.14159265*denom*denom);
    float k=.125*(roughness+1.)*(roughness+1.);
    float smith=(nv/(nv*(1.-k)+k))*(nl/(nl*(1.-k)+k));
    float fresnel=.028+.972*pow(1.-sat(dot(H,V)),5.);
    return distribution*smith*fresnel*.25/nv;
}
vec3 eye_colour(vec2 uv, vec3 eye, vec3 light, vec3 cornea, vec3 contact, mat3 to_head) {
	vec2 q = (uv-vec2(.26355,.9324))/vec2(.05628,.05710);
	if(princess){
		// The two corneal charts have the same UV orientation. Register
		// the pigment to the sculpted optical axes with opposing offsets.
		q+=vec2((wedding_fire?.009*sign(head_position.x)+.023:.008),(wedding_fire?.004:-.016)-sign(head_position.x)*.012);
		return mithila_eyes(q,normalize(to_head*eye),normalize(to_head*light),eye,cornea,contact);
	}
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
	if(videha)lid*=princess?.71:.86;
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
	vec2 centre = (princess?vec2(-.071,-.079):vec2(.064,-.027)) + vec2(1.,-1.)*(.123*local_eye.xy+.061*local_light.xy);
	float spec_r = length((q-centre)*vec2(1.,1.38));
	float window = 1.-smoothstep((princess?.022:.019),(princess?.066:.047)+aa*.38,spec_r);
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
	c+=vec3(.134,.084,.036)*arc*sat(q.y*4.2)*(.36+.64*dome)*(princess?.42:1.);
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
			if(princess)h=(h-vec3(.0,.002,-.001))/vec3(1.107,1.111,1.074);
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
	if(videha){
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
		soften_plane=base*(princess?.22:1.-.85*expression_lines.x);
		vec3 soft_tone=neck_tone*vec3(1.045,1.036,1.039);
		vec3 pigment_average=textureLod(pigment,UV,3.).rgb;
		paint=mix(paint,mix(pigment_average,soft_tone,.54),.59*soften_plane);
		float bow=.389+.016*u*u-.003*exp(-pow(abs(u-.231)*6.,2.));
		float edge=.424-.018*u*u;
		float colour=smoothstep(bow-.004,bow+.003,lip_uv.y)*(1.-smoothstep(edge-.004,edge+.005,lip_uv.y));
		colour*=1.-smoothstep(.039,.053,lip_uv.x);
		vec3 rouge=princess?vec3(1.079,.789,.761):vec3(1.086,.876,.861);
		paint=mix(paint,paint*rouge,colour*(princess?.16:.684-.294*expression_lines.x));
		lip_film=colour*smoothstep(.401,.409,lip_uv.y)*(1.-smoothstep(.417,.424,lip_uv.y));
		// Let a little light return from the cheek into the lower lid.
		// Keep the lash roots dark at either end of the eye.
		vec2 lid=(vec2(lip_uv.x,under)-vec2(.066,.314))/vec2(.047,.030);
		lower_lid=exp(-dot(lid,lid))*smoothstep(.285,.302,under);
		lower_lid*=princess?1.:.81-.59*expression_lines.x;
		paint=mix(paint,neck_tone*vec3(1.037,.982,.961),(princess?.079:.476)*lower_lid);
		// A tapered shadow under the individual brow hairs. UV space keeps
		// it registered to the skin when the brow follows the question.
		float arc_x=clamp((lip_uv.x-.024)/.107,0.,1.);
		float ridge=.248-.0123*sin(arc_x*3.4)+.007*pow(arc_x,5.);
		ridge-=.0014*smoothstep(.498,.502,UV.x);
		float radius=.0057*(1.-.68*smoothstep(.42,.99,arc_x));
		float brow=1.-smoothstep(.22,1.21,abs(UV.y-ridge)/radius);
		brow*=smoothstep(.024,.037,lip_uv.x)*(1.-smoothstep(.102,.132,lip_uv.x));
		paint=mix(paint,vec3(.121,.057,.048),(princess?.046:.192)*brow);
		if(princess){
			// The lids and eyebrow already have individual fibres on top
			// of the chart. Don't let their roots merge into a solid line.
			paint+=brow*vec3(.012,.007,.004)*(.89+.11*arc_x);
			// Keep the strand detail and warm lip edge from the new fitted
			// complexion map. The dark seam belongs to the mouth lining.
			// Break the continuous highlight at the corners.
			float lip=smoothstep(.005,.023,lip_uv.x)*(1.-smoothstep(.028,.046,lip_uv.x));
			float line=lip_uv.y-(.405-.002*u);
			float corners=smoothstep(-.008,-.002,line)*(1.-smoothstep(.009,.017,line));
			paint=mix(paint,paint*vec3(1.015,.97,.974),lip*corners);
			float kajal=smoothstep(.021,.037,lip_uv.x)*(1.-smoothstep(.088,.105,lip_uv.x));
			float fold=.298-.027*pow(abs((lip_uv.x-.057)*19.),2.);
			float root=1.-smoothstep(.0008,.0058,abs(UV.y-fold));
			paint=mix(paint,vec3(.214,.122,.081),.048*root*kajal);
		}
		// Resolve the vermilion disc on the same UV chart, even at a
		// distance where the original pigment spans only a few pixels.
		vec2 mark_centre=princess?vec2(.5,.2373):vec2(.5,.2338);
		vec2 kumkum=(UV-mark_centre)/(princess?vec2(.0055,.0059):vec2(.0051,.0059)*(.85+expression_lines.x*.31));
		float dot_radius=length(kumkum);
		float softness=clamp(fwidth(dot_radius),.12,.57);
		vec3 vermilion=mix(vec3(.659,.091,.054),vec3(.43,.032,.018),smoothstep(.23,1.,dot_radius));
		if(princess)vermilion=vec3(.647,.054,.057);
		paint=mix(paint,vermilion,1.-smoothstep(1.-softness,1.+softness,dot_radius));
		if(princess){
			// Fine gold rim around the vermilion. In a wide frame the
			// subpixel thread gives way to the solid centre.
			float halo=1.-smoothstep(.063,.21+softness*.49,abs(dot_radius-1.13));
			paint=mix(paint,vec3(.91,.601,.256),halo*.13*(1.-smoothstep(.17,.54,softness)));
		}
		if(princess)p=(p-vec3(0.,.002,-.001))/vec3(1.107,1.111,1.074);
		vec2 cheeks=vec2(abs(p.x)-.041,p.y-.059)/vec2(.031,.024);
		paint*=1.+vec3(.019,-.015,.005)*exp(-dot(cheeks,cheeks))*smoothstep(.061,.094,p.z);
	}
	vec3 transfer = (texture(visibility,UV).rgb-vec3(.50196))*2.008;
	float access = sat(length(transfer));
	// Fade the baked cheek lighting before the sparsely mapped skin
	// below the ear. Keep the shadow under the chin in front.
	float behind_jaw=1.-smoothstep(.009,.055,p.z);
	float join=1.-smoothstep(-.008+.016*behind_jaw,.018+.012*behind_jaw,p.y);
	float collar=1.-smoothstep(-.010,.010,head_position.y);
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
		paint=mix(paint,ink,fade*(.283-.109*comb));
		vec2 zone=vec2((abs(p.x)-.029)/.023,(p.y-.111)/.009);
		float orbit=exp(-dot(zone,zone))*smoothstep(.066,.093,p.z);
		slope.y+=.077*fade*resolve*(tuft-.5);
		bent=normalize(mix(bent,n,.267*orbit+.122*smoothstep(.063,.115,p.z)));
	}
	if(videha){
		// Diffuse return from the lower orbital rim and a warm cheek plane.
		float soften=princess?.411:(.67+.24*expression_lines.x);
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
	paint*=1.+vec3(.061,-.006,.013)*colour_wash;
	paint*=1.+vec3(-.055,-.021,.039)*under_eye*clear_skin;
	paint+=clear_skin*detail_tone.z*vec3(.031,.013,.006)*smoothstep(.0,.027,p.y);
	// Local highlights above the eyelid flicker gently as the actor turns.
	oil *= smoothstep(.18,.46,paint.r)*(1.-smoothstep(.78,.94,paint.r));
	if(videha){
		// At the skin's shared neck ring both materials use the same
		// pigment, normal and roughness irrespective of costume and age.
		float transition=collar;
		paint=mix(paint,neck_tone*skin_filter,transition);
		normal=normalize(mix(normal,n,transition));
		// A smooth light falloff between the lid margin and upper cheek.
		normal=normalize(mix(normal,bent,.33*lower_lid));
		if(princess){
			// Diffuse return from the veil and the opposite cheek.
			// Preserve the nostrils, the wet lip and the lash line.
			float side=smoothstep(.018,.04,abs(p.x));
			float face=smoothstep(.025,.096,p.z);
			vec3 mask=vec3(abs(p.x)-.041,p.y-.05,p.z-.085)/vec3(.043,.048,.05);
			float cheek_soft=exp(-dot(mask,mask))*side*clear_skin;
			vec3 round_plane=normalize(mat3(MODEL_MATRIX)*vec3(p.x*9.6,(p.y-.062)*5.4,1.));
			float lower=face*(1.-smoothstep(.014,.025,p.y))*smoothstep(-.006,.005,p.y);
			float strength=.199*cheek_soft+.181*lower;
			oil*=1.-.31*cheek_soft-.28*cheek;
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
	float grain_weight=skin_zone*(princess?.21:1.);
	paint+=grain_weight*(vec3(.065,.031,.018)*pigment_field-vec3(.049,.039,.024)*fleck);
	oil=clamp(oil+skin_zone*(.18*pigment_field-.075*fleck),.0,1.);
	if(archer!=0){
		// Warm the helix, nose and mouth separately from the cool plane
		// over the lower jaw. Preserve the white forehead markings.
		float beard_zone=front*(1.-smoothstep(.036,.071,p.y))*smoothstep(.012,.035,abs(p.x));
		float warmth=.84*nose+.43*ear+.47*cheek;
		vec2 mouth=(UV-vec2(.5,.405))/vec2(.052,.021);
		paint*=1.+vec3(-.034,.071,-.068)*(1.-smoothstep(.28,1.13,length(mouth)));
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
	paint *= 1.+(.23*fine+(videha?.076:.104)*detail.z)*(1.-collar);
	if(!videha) {
		// Vary the colour and width of the chin and cheek sheen without
		// changing the eyebrows, tilak, lips or the registration at the ear.
		float beard=(1.-smoothstep(.006,.057,p.y))*smoothstep(.021,.052,abs(p.x));
		float jaw=beard*smoothstep(-.006,.016,p.y);
		paint*=1.+clear_skin*(vec3(.017,.024,.015)*cheek+vec3(-.073,-.031,.005)*jaw);
		oil*=1.-.17*maturity+.14*cheek;
		if(neck_tone.r>.0) {
			float match_tone=collar;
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
	vec3 lit=dermis(paint,n,bent,normal,v,point,access,oil,translucent*(1.-collar),TIME,INV_VIEW_MATRIX[0].xyz);
	if(videha && !princess){
		float beauty=smoothstep(-.014,.023,p.y);
		lit+=paint*beauty*vec3(.094,.088,.081)*(.75+.25*sat(dot(n,v)));
		float gleam=pow(sat(dot(normal,normalize(v+vec3(-.27,.41,.63)))),32.);
		lit+=vec3(.138,.101,.083)*gleam*lip_film;
	}
    if (princess && UV.x>=0. && UV.y<.75) {
        vec3 Hp=head_position;
        vec3 right_axis=INV_VIEW_MATRIX[0].xyz;
        vec3 sky_axis=INV_VIEW_MATRIX[1].xyz;
        vec3 key=normalize(.976*v-(wedding_fire?.583:.476)*right_axis+(wedding_fire?.614:.536)*sky_axis);
        vec3 return_light=normalize(.822*v+right_axis*1.16+sky_axis*.261);
        vec3 fire=normalize(wick_at(point,TIME));
        vec3 edge=normalize(-v*.69+sky_axis*.75+right_axis*.91);
        vec3 gn=normalize(mix(mix(n,bent,.185),normal,.315));
        // Integrate light over the round plane below the orbit. The film
        // on the waterline and the actual lid margin keep their own normals.
        vec2 lower_plane=(vec2(abs(Hp.x),Hp.y)-vec2(.032,.080))/vec2(.017,.0087);
        float rounded=exp2(-dot(lower_plane,lower_plane))*smoothstep(.074,.094,Hp.z);
        rounded*=1.-smoothstep(.083,.091,Hp.y);
        vec3 orchard=normalize(mat3(MODEL_MATRIX)*vec3(Hp.x*13.1,.064,1.));
        gn=normalize(mix(gn,orchard,rounded*(wedding_fire?.29:.697)));
        float natural=1.-sat(dot(gn,v));
        float keycos=dot(gn,key);
        float skycos=dot(gn,return_light);
        float wrap=.443;
        float wrapped=sat((keycos+wrap)/(1.+wrap));
        float red_band=smoothstep(-wrap,.35,keycos)*(1.-smoothstep(.05,.71,keycos));
        float diffuse_return=sat((skycos+.27)/1.27);
        float thin_ear=sat(.68*ear+.17*nose+.205*cheek+.13*under_eye);
        float fringe=pow(natural,3.5)*wrapped;
        float open_light=clamp(access,.43,1.);
        float ao=mix(.879,1.,open_light);
        // Match the game shader's display-space pipeline, retaining the
        // distance lights from the original dermis on all costumes.
        vec3 warm=vec3(.972,.439,.172)*(wedding_fire?.076:.016)*sat(dot(gn,fire));
        vec3 key_tint=vec3(.81,.854,.864);
        vec3 bounce=vec3(.149,.156,.176)*diffuse_return;
        vec3 residual=vec3(.192,.183,.197);
        vec3 irradiance=residual+key_tint*wrapped+bounce+warm;
        vec3 trans=vec3(.82,.25,.11)*red_band*.28*(.23+thin_ear);
        vec3 fuzz=vec3(.942,.735,.56)*fringe*.123;
        vec3 raw=texture(pigment,UV).rgb;
        vec2 columella=(UV-vec2(.5,.364))/vec2(.0087,.0084);
        vec3 foundation=vec3(.663,.392,.264);
        raw=mix(raw,max(raw,foundation),.684*exp(-dot(columella,columella)));
        float illumination_zone=smoothstep(.023,.095,Hp.z)*smoothstep(-.007,.016,Hp.y);
        vec3 surface=mix(paint,raw,illumination_zone*.79);
        vec2 bindi=((UV-vec2(.5,.2373))/vec2(.0055,.0059));
        float vermilion=1.-smoothstep(.905,1.104+min(.62,fwidth(length(bindi))),length(bindi));
        surface=mix(surface,vec3(.589,.064,.052),vermilion);
        vec3 ss=surface*sqrt(max(vec3(.03),irradiance+trans))*(ao*.955);
        // A narrow scattering lobe across bridge and mouth softens small
        // pigment transitions. Skip the lashes, nostril and wet lip line.
        vec3 broader=textureLod(pigment,UV,3.31).rgb;
        float ala_zone=exp2(-dot((UV-vec2(.5,.341))*vec2(33.,39.),(UV-vec2(.5,.341))*vec2(33.,39.)));
        float deep_safe=smoothstep(.343,.513,raw.r);
        float clarity=smoothstep(.253,.302,UV.y)*(1.-smoothstep(.375,.407,UV.y));
        float spread=mix(.261,.55,ala_zone)*clarity*deep_safe;
        ss+=clamp(broader-raw,vec3(-.105),vec3(.131))*spread*vec3(.981,.857,.804);
        float melanin=smoothstep(.211,.49,surface.r)*smoothstep(.065,.171,surface.r-surface.b);
        float coat=clamp(.329+.387*bridge+.18*cheek+.128*oil+.12*detail_tone.z,.2,1.);
        float scatter=sita_ggx(gn,v,key,.493-.052*detail_tone.z);
        // The broad key leaves a soft ridge on the bridge. At noon
        // the smaller oil reflection is strongest over the cheeks.
        vec2 dorsal=vec2(Hp.x/.009,(Hp.y-.083)/.019);
        float nose_ridge=exp2(-dot(dorsal,dorsal));
        float local_rough=mix(.477,.409,sunset);
        float grease=sita_ggx(gn,v,key,local_rough-.048*detail.z+.061*nose_ridge);
        float shape=mix(.53,.931,coat);
        vec3 reflected=vec3(1.,.948,.923)*(scatter*shape*.91+grease*coat*.28)*(1.-.47*nose_ridge);
        float edge_lamp=pow(sat(dot(gn,edge)),2.45)*natural;
        ss+=(fuzz+reflected)*melanin*open_light*(1.-vermilion);
        ss+=vec3(.469,.329,.212)*edge_lamp;
        // A warm strip of light grazes the moving jaw in the ceremony.
        // Under the open sky it becomes a broader, cooler fill.
        float side_sheen=pow(sat(dot(gn,normalize(-.414*v+.899*right_axis+.294*sky_axis))),1.8);
        float hairline_shade=smoothstep(.047,.074,abs(Hp.x))*smoothstep(.069,.126,Hp.y);
        vec3 transmitted=mix(vec3(.143,.113,.091),vec3(.246,.115,.036),sunset);
        ss+=transmitted*side_sheen*melanin;
        ss*=vec3(1.)-vec3(.218,.221,.237)*hairline_shade;
        // In the morning scene a warm pool of sun reaches the far cheek,
        // balanced by blue skylight reflected from the shaded court.
        if(!wedding_fire) {
            vec3 sun=normalize(-.953*right_axis+.678*sky_axis-.081*v);
            float nl=sat((dot(gn,sun)+.31)/1.31);
            vec3 direct=vec3(.036,.028,.017)*nl*nl;
            vec3 fill=vec3(.531,.697,.981)*(.014+.043*natural)*sat(skycos+.25);
            float skyspec=pow(sat(dot(gn,normalize(v+sun))),18.)*(1.-.53*nose_ridge);
            ss*=mix(vec3(.969,.986,.991),vec3(1.006,1.004,.993),nl);
            ss+=(direct+fill+vec3(.023,.024,.025)*skyspec)*melanin*open_light*(1.-.56*nose_ridge);
        }
        // Fine colour variation in pores, lower eyelid, a softer blush toward
        // the cheek and the covered wet film above the lower lash line.
        vec2 location=vec2(abs(Hp.x),Hp.y);
        vec2 malar_offset=(location-vec2(.035,.071))/vec2(.017,.013);
        float highpoint=exp(-dot(malar_offset,malar_offset))*smoothstep(.065,.097,Hp.z);
        ss+=vec3(.017,.032,.036)*highpoint*pow(sat(dot(gn,v)),.71);
        ss+=vec3(.066,.062,.059)*(detail_tone.z+.479*detail.z)*(.62+.38*smoothstep(.023,.076,Hp.y))*melanin;
        vec2 lip_uv=(UV-vec2(.5,.405))/vec2(.057,.021);
        float cushion=1.-smoothstep(.627,1.083,length(lip_uv));
        ss*=1.-vec3(.016,.044,.05)*cushion;
        ss+=vec3(.132,.119,.106)*lip_film*(wedding_fire?1.:.675)*pow(sat(dot(gn,normalize(key+v))),19.);
        vec2 neck_roll=(location-vec2(.006,.004))/vec2(.032,.018);
        vec2 dimple=(location-vec2(.028,.041))/vec2(.006,.008);
        vec2 nose_wing=(location-vec2(.012,.057))/vec2(.007,.0035);
        float ala=exp(-dot(nose_wing,nose_wing));
        ss=mix(ss,max(ss,vec3(.334,.169,.12)),ala*.523);
        ss+=vec3(.057,.035,.022)*exp(-dot(dimple,dimple));
        vec2 soft_line=(location-vec2(.026,.041))/vec2(.006,.0065);
        float smile_fold=exp2(-dot(soft_line,soft_line))*smoothstep(.025,.061,Hp.z);
        ss=mix(ss,ss*vec3(.99,.981,.97)+vec3(.062,.052,.045)*(1.-ss),smile_fold);
        // Scatter light into the plane between the ala and upper lip.
        vec2 phil=(location-vec2(.005,.054))/vec2(.009,.0042);
        ss+=vec3(.052,.038,.03)*exp(-dot(phil,phil))*(wedding_fire?.812:.34);
        ss+=vec3(.013,.009,.006)*exp(-dot(neck_roll,neck_roll));
        vec2 mental_pad=(location-vec2(.0,.014))/vec2(.023,.011);
        ss+=vec3(.048,.067,.065)*exp(-dot(mental_pad,mental_pad))*smoothstep(.056,.088,Hp.z);
        vec2 forehead=(location-vec2(.018,.123))/vec2(.022,.008);
        ss+=vec3(.0,.035,.041)*exp(-dot(forehead,forehead))*(1.-vermilion)*melanin;
        vec2 under_nose=(location-vec2(.006,.06))/vec2(.008,.0042);
        ss+=vec3(.038,.034,.029)*exp(-dot(under_nose,under_nose));
        // A second, softer source grazes the near temple and cheek.
        float incidence=max(dot(gn,normalize(-right_axis*.773+sky_axis*.303-v*.24)),.0);
        vec3 bounce_edge=mix(vec3(.109,.123,.127),vec3(.193,.102,.048),sunset);
        ss+=bounce_edge*pow(incidence,1.68)*melanin*(1.-vermilion)*(1.-ear*.36);
        vec2 lip_offset=(location-vec2(.007,.03))/vec2(.015,.0064);
        float bottom_lip=exp(-dot(lip_offset,lip_offset))*smoothstep(.08,.102,Hp.z);
        ss*=1.-vec3(.055,.101,.091)*bottom_lip*(wedding_fire?.27:1.);
        float cheek_roll=exp(-dot((location-vec2(.041,.064))*vec2(62.,74.),(location-vec2(.041,.064))*vec2(62.,74.)));
        ss*=1.-vec3(.0,.035,.014)*cheek_roll;
        float submental=(1.-smoothstep(-.008,.005,Hp.y))*smoothstep(.029,.066,Hp.z);
        ss*=1.-.041*submental;
        // Cast shadow of the forehead pendant and the side chains.
        float temple_h=.144-.169*location.x-5.35*location.x*location.x;
        float seam=(location.y-temple_h)/.0042;
        vec2 charm=(location-vec2(.0,.1315))/vec2(.0109,.0117);
        float bindi_shadow=exp(-dot(charm,charm))*.227+.129*exp(-seam*seam);
        vec2 nath_plane=vec2((Hp.x-.01436)*1.096,Hp.y-.05377);
        float nath_distance=abs(length(nath_plane)-.00947);
        float nath_contact=exp2(-pow(nath_distance*631.,2.));
        nath_contact*=smoothstep(.087,.111,Hp.z)*(1.-smoothstep(.058,.064,Hp.y));
        bindi_shadow+=nath_contact*.134;
        float shade_veil=smoothstep(.116,.142,location.y)*.147;
        float jaw_side=smoothstep(.029,.064,location.x)*(1.-smoothstep(.054,.10,location.y));
        vec2 mouth_shade=(location-vec2(.003,.024))/vec2(.017,.0044);
        float contact=bindi_shadow*(wedding_fire?1.:.34)+shade_veil+(wedding_fire?.064:.029)*jaw_side+.071*exp(-dot(mouth_shade,mouth_shade));
        ss*=1.-contact*vec3(.898,1.02,1.075);
        vec2 bridge_glow=(location-vec2(.0,.083))/vec2(.0047,.017);
        ss+=vec3(.015,.023,.026)*exp(-dot(bridge_glow,bridge_glow))*(wedding_fire?1.:.34);
        vec2 nose_tip=(location-vec2(.002,.0652))/vec2(.0046,.0038);
        ss+=vec3(.04,.049,.054)*exp(-dot(nose_tip,nose_tip))*(wedding_fire?1.:.664);
        vec2 alar=(location-vec2(.003,.051))/vec2(.007,.0042);
        ss+=vec3(.084,.055,.032)*exp(-dot(alar,alar))*(wedding_fire?.903:.479);
        vec2 brow_hairs=(location-vec2(.031,.113))/vec2(.016,.006);
        vec2 arc_mouth=(location-vec2(.021,.035))/vec2(.009,.003);
        float lip_edge=exp(-dot(arc_mouth,arc_mouth));
        // Restore the warmer roll above the seam without lifting the mouth interior.
        float cu=abs(UV.x-.5);
        float bow_edge=.385+.010*smoothstep(.016,.042,cu);
        float vermilion_lip=smoothstep(bow_edge-.002,bow_edge+.004,UV.y)*(1.-smoothstep(.398,.404,UV.y))*(1.-smoothstep(.035,.046,cu));
        ss+=vec3(.058,.039,.034)*vermilion_lip;
        ss+=vec3(.029,.021,.016)*lip_edge;
        float brow_shine=(1.-smoothstep(.054,.4,surface.r))*exp(-dot(brow_hairs,brow_hairs));
        ss+=vec3(.044,.027,.019)*brow_shine;
        // Reflected cheek colour softens the trough below the lower lid.
        // Keep the actual rim and individual brow fibres in place.
        vec2 orbit=(location-vec2(.03,.0858))/vec2(.018,.00366);
        float gentle=exp2(-dot(orbit,orbit))*smoothstep(.068,.091,Hp.z);
        ss+=vec3(.025,.021,.019)*gentle*(wedding_fire?.89:.32);
        float temple_taper=smoothstep(.033,.053,location.x);
        ss+=vec3(.042,.03,.017)*brow_shine*temple_taper;
        vec2 commissure=(location-vec2(.028,.039))/vec2(.0058,.0079);
        float crease=exp(-dot(commissure,commissure));
        ss+=vec3(.044,.031,.021)*crease*(1.-smoothstep(.64,.89,ss.r));
        // The pigment of the outer lid stretches above the lashes on
        // closure. Give it its own soft metallic fold, following the globe.
        float width_along=(location.x-.030)/.016;
        float fold_height=(location.y-.093-.0016*width_along-abs(width_along)*.0015);
        float swept=smoothstep(.010,.018,location.x)*(1.-smoothstep(.042,.051,location.x))*smoothstep(.069,.094,Hp.z);
        float cover=smoothstep(-.0007,.0019,fold_height)*(1.-smoothstep(.0074,.0116,fold_height))*swept;
        float curved=exp2(-1.42*width_along*width_along);
        float light_lid=exp2(-pow(abs(fold_height-.0044)*302.,2.))*curved;
        vec3 shimmer=mix(vec3(.299,.134,.092),vec3(.766,.445,.278),.273+.684*light_lid);
        shimmer+=vec3(.052,.036,.023)*detail_tone.z;
        // A warm lid just above the lash roots stops bright points showing
        // between fibres as the moving eyelid rolls over the eye.
        float lash_span=(cu-.068)/.020;
        float lash_arc=.2692+.004*lash_span*lash_span;
        float kohl_width=smoothstep(.044,.055,cu)*(1.-smoothstep(.079,.087,cu))*(1.-close_lid);
        float kohl=exp2(-pow(abs(UV.y-lash_arc)*385.,2.))*kohl_width;
        ss=mix(ss,vec3(.407,.221,.149),kohl*.46);
        float lid_roll=exp2(-pow(abs(UV.y-lash_arc+.0054)*306.,2.))*kohl_width;
        ss+=vec3(.076,.041,.029)*lid_roll;
        vec2 brow_bridge=(location-vec2(.008,.107))/vec2(.006,.008);
        ss+=vec3(.054,.046,.039)*exp(-dot(brow_bridge,brow_bridge));
        ss=mix(ss,shimmer,cover*smoothstep(.34,.939,close_lid)*.954);
        // A subtle reflected accent below the lower tear film.
        vec2 tear_distance=vec2(width_along,(location.y-.089-.00226*width_along*width_along-.00121*width_along)*917.);
        ss+=vec3(.045,.032,.023)*exp(-dot(tear_distance,tear_distance))*swept*(1.-close_lid);
        // Compress bright diffuse ridges against the actual tone of the
        // surrounding skin. Keep the reflected colour in the cheeks.
        vec2 sulcus=(location-vec2(.032,.044))/vec2(.0053,.0089);
        float crease_fill=exp(-dot(sulcus,sulcus))*smoothstep(.062,.079,Hp.z);
        ss+=vec3(.036,.026,.02)*crease_fill*(1.-smoothstep(.548,.812,ss.r));
        vec2 contour=(location-vec2(.044,.054))/vec2(.013,.016);
        float shade=exp(-dot(contour,contour));
        ss*=1.-vec3(.029,.039,.024)*shade;
        vec2 cheek_line=(location-vec2(.034,.079))/vec2(.018,.005);
        float translucence=exp2(-dot(cheek_line,cheek_line));
        ss=mix(ss,ss*vec3(.986,.968,.974),translucence);
        float value=dot(ss,vec3(.38,.48,.14));
        float excess=max(.0,value-.598);
        float shoulder=excess-excess/(1.+excess*(wedding_fire?.97:1.86));
        ss-=vec3(1.132,.971,.946)*shoulder;
        ss*=mix(vec3(.99,.959,.982),vec3(.988,.971,.993),sunset);
        // UV anchor keeps the little smile crease attached to the skin.
        float around_corner=(UV.y-.398)*40.;
        float fold_arc=.054-.009*around_corner*around_corner;
        float fold_mid=exp2(-pow(abs(cu-fold_arc)*376.,2.));
        float fold_relief=fold_mid*smoothstep(.371,.385,UV.y)*(1.-smoothstep(.396,.409,UV.y));
        ss+=vec3(.058,.045,.034)*fold_relief;
        // Scatter warm light into the trough below the lower lid.
        vec2 eye_bag=(location-vec2(.028,.0829))/vec2(.0174,.0044);
        float eye_ridge=exp2(-dot(eye_bag,eye_bag))*smoothstep(.075,.091,Hp.z);
        ss+=vec3(.041,.039,.033)*eye_ridge*(wedding_fire?.83:.278);
        // Short hairs leave a penumbra that follows the face, even when
        // a fine wisp is thinner than a projected pixel.
        float side_edge=length(vec2(location.x,Hp.z-.018));
        float roots=smoothstep(.048,.061,location.x)*smoothstep(.071,.096,location.y);
        float taper=smoothstep(.065,.086,side_edge);
        ss*=vec3(1.)-vec3(.212,.309,.355)*roots*taper;
        // Contact at the stud and a penumbra on the wing below the gold wire.
        vec3 piercing=(Hp-vec3(.01194,.06378,.11468))/vec3(.00146,.00135,.0026);
        float seat=exp2(-dot(piercing,piercing));
        vec2 arc_mid=vec2(Hp.x-.0124,Hp.y-.0554);
        float hoop_dist=abs(length(arc_mid)-.0079);
        float nath=exp2(-pow(hoop_dist*883.,2.))*smoothstep(.101,.113,Hp.z);
        nath*=smoothstep(.009,.013,Hp.x)*(1.-smoothstep(.017,.022,Hp.x));
        ss*=1.-vec3(.334,.459,.522)*seat-vec3(.114,.142,.163)*nath;
        // A broad source out of the frame puts a soft glint across the
        // lower lip. Near the nose the return is warmer and less polished.
        vec2 lip_sheen=(location-vec2(.007,.0302))/vec2(.0117,.0041);
        float gloss=exp2(-dot(lip_sheen,lip_sheen))*smoothstep(.092,.101,Hp.z);
        float incidence_mouth=pow(sat(dot(gn,normalize(v+key))),10.);
        ss+=vec3(.077,.061,.057)*gloss*(.44+.56*incidence_mouth)*(1.+detail.z);
        vec2 nasal_patch=vec2(cu/.0097,(UV.y-.362)/.0074);
        float soft_center=exp2(-dot(nasal_patch,nasal_patch));
        ss+=vec3(.153,.119,.091)*soft_center;
        // At grazing angles, light picks up on the moist inner lash edge.
        vec2 shadow_arch=(location-vec2(.032,.088))/vec2(.016,.0047);
        ss+=vec3(.043,.041,.037)*exp(-dot(shadow_arch,shadow_arch))*(1.-close_lid)*(wedding_fire?.934:.448);
        vec2 sac=(location-vec2(.031,.087))/vec2(.0138,.0026);
        float roll_under=exp(-dot(sac,sac));
        ss+=vec3(.054,.039,.027)*roll_under*smoothstep(.078,.09,Hp.z)*(wedding_fire?.832:.443);
        vec2 arc_of_brow=(location-vec2(.024,.101))/vec2(.019,.006);
        float lidsheen=exp2(-dot(arc_of_brow,arc_of_brow));
        ss+=vec3(.069,.043,.023)*lidsheen*melanin;
        vec2 inner_eye=(location-vec2(.016,.094))/vec2(.005,.0046);
        ss+=vec3(.086,.049,.029)*exp2(-dot(inner_eye,inner_eye));
        // The returning sky is reflected by the cheekbone, with a
        // finer crescent over the upper nose and a soft satin lip.
        vec2 soft_cheek=(location-vec2(.041,.071))/vec2(.015,.012);
        // Fill the turn from the cheekbone to the jaw with softer light
        // from the pale courtyard paving. Preserve the crease at the lip.
        vec2 cheek_side=(location-vec2(.049,.054))/vec2(.016,.023);
        float bounce_face=exp2(-dot(cheek_side,cheek_side))*melanin;
        float reflected_terrace=smoothstep(.043,.09,Hp.z)*(.68+.32*sat(dot(v,gn)));
        ss+=vec3(.142,.094,.073)*reflected_terrace*bounce_face*(wedding_fire?.24:1.);
        vec2 midface=(location-vec2(.014,.049))/vec2(.016,.0091);
        ss*=1.-vec3(.091,.127,.119)*exp2(-dot(midface,midface))*melanin*(wedding_fire?.19:1.);
        float under_lid=exp2(-dot(lower_plane,lower_plane))*smoothstep(.08,.092,Hp.z);
        ss*=1.-vec3(.034,.047,.049)*under_lid*(wedding_fire?.21:1.);
        float away=pow(sat(dot(v,gn)),.362);
        float lustre=pow(sat(dot(normalize(key+v),gn)),13.6);
        ss+=vec3(.079,.071,.065)*exp2(-dot(soft_cheek,soft_cheek))*away*(.36+.69*lustre);
        vec2 wet_accent=(location-vec2(.003,.0311))/vec2(.008,.003);
        float wetlip=exp2(-dot(wet_accent,wet_accent));
        ss+=vec3(.026,.019,.016)*wetlip*smoothstep(.094,.106,Hp.z)*(.79+.662*detail.z);
        vec2 mouth_body=(location-vec2(.01,.035))/vec2(.009,.0048);
        ss+=vec3(.023,.011,.008)*exp2(-dot(mouth_body,mouth_body));
        vec2 lower_line=(location-vec2(.018,.032))/vec2(.006,.004);
        ss*=1.-vec3(.047,.076,.07)*exp(-dot(lower_line,lower_line));
        vec2 arch_glint=(location-vec2(.039,.107))/vec2(.014,.0029);
        ss+=vec3(.073,.053,.043)*exp(-dot(arch_glint,arch_glint))*melanin;
        float cheeks_line=smoothstep(-.019,.029,Hp.y);
        float strength=cheeks_line*(.594+.362*smoothstep(.03,.081,Hp.z));
        lit=mix(lit,ss,strength);
        vec3 throat=videha_throat(point,n,v,normalize(v-.656*right_axis+.554*sky_axis),normalize(v+1.34*right_axis+.164*sky_axis));
        float neck_blend=1.-smoothstep(-.019,.009,Hp.y);
        float chin_slope=1.-smoothstep(.061,.099,Hp.z);
        lit=mix(lit,throat,neck_blend*chin_slope);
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
			float mid=1.-smoothstep(.007,.024,abs(head_position.x));
			float upper=smoothstep(-1.402,-1.325,UV.x);
			vec3 ivory_light=mix(vec3(.262,.119,.09),vec3(.934,.839,.724),sqrt(edge));
			float soft_light=.621+.212*sat(dot(n,v))+.167*sat(dot(n,primary));
			enamel=mix(enamel,ivory_light*soft_light,(.16+.43*upper)*mid);
            float glint=exp(-pow(abs(UV.y-.854)*7.77,2.));
            enamel*=.591+.185*smoothstep(.37,.799,UV.y)+.108*mid;
            enamel+=vec3(.069,.057,.042)*glint*mid*pow(sat(dot(n,v)),6.);
		}
		lit = UV.x< -1.72 ? vec3(.138,.052,.043) : enamel + .119*glass*UV.y;
	} else if (princess && UV.x<-.65) {
		// The pin shares skin morphs while the gold and pearl reflect
		// the court and fire in the same space as her other ornaments.
		vec3 ray=reflect(-v,n);
		vec3 key=normalize(mix(DAY_KEY,normalize(wick_at(point,TIME)),sunset));
		vec3 env=nearby_light(ray);
		float flash=pow(sat(dot(ray,key)),36.);
		float wrap=sat(.54+.46*dot(n,key));
		vec3 gilt=vec3(.946,.654,.291)*(.271+.587*wrap+.556*env);
		vec3 pearl=vec3(.929,.858,.737)*(.45+.567*wrap)+.178*env;
		float sparkle=sat(dot(ray,normalize(v+.36*INV_VIEW_MATRIX[0].xyz)));
		sparkle=sparkle*sparkle;
		lit=mix(gilt,pearl,UV.y)+vec3(1.,.942,.811)*(.51*flash+.337*sparkle*sparkle);
	} else if (UV.x<-.1) {
		// Actual lid margins, including a narrow meniscus that moves in a blink.
		vec3 lashes = mix(vec3(.204,.112,.078),vec3(.068,.038,.029),UV.y);
		if(princess) {
            // A taper narrower than a screen pixel reflects the warm lid
            // through the gaps between the tips of neighbouring lashes.
            float tip=1.-smoothstep(.225,.83,UV.y);
            float faint=smoothstep(.13,.53,fwidth(UV.y));
            vec3 lid_reflex=mix(vec3(.42,.23,.162),vec3(.476,.265,.18),close_lid);
            lashes=mix(lashes,lid_reflex,sat(tip*.74+faint*.657));
        }
		float wet = pow(sat(dot(v,n)),5.);
		vec3 tear = mix(vec3(.249,.102,.081),vec3(.582,.393,.285),wet*UV.y);
		float line = sat(dot(normalize(v+DAY_KEY),n));
		tear += vec3(.285,.232,.187)*pow(line,39.)*UV.y;
        if(princess){
            // The lower waterline is lit mostly by the adjacent cheek.
            float inner=1.-smoothstep(.016,.023,abs(head_position.x));
            tear=mix(tear,vec3(.49,.285,.222),.481+.106*inner);
            tear+=vec3(.136,.103,.094)*pow(line,26.)*UV.y;
            float side_tear=dot(n,normalize(v-.331*INV_VIEW_MATRIX[0].xyz+.541*INV_VIEW_MATRIX[1].xyz));
            tear+=vec3(.196,.182,.169)*pow(sat(side_tear),19.)*(.36+.64*UV.y);
        }
		lit = UV.x<-.4 ? tear : lashes;
		if (UV.x>-.4 && UV.x<-.306) {
			// Brow filaments rise above the pigment and turn with the ridge.
			vec3 hair = mix(vec3(.274,.157,.099),vec3(.079,.047,.032),UV.y);
			lit = hair*(.76+.51*sat(dot(n,DAY_KEY)))+line*line*vec3(.024,.019,.014);
			if(princess)lit=mix(vec3(.233,.167,.126),vec3(.132,.085,.064),smoothstep(.009,.019,abs(head_position.x)))*(.971+.251*UV.y+.147*line);
			if(archer!=0)lit+=vec3(.081,.059,.047)*(.79+.36*line);
		}
	}
	vec2 eye_zone = abs(UV-vec2(.26355,.9324));
	if (eye_zone.x<.05641 && eye_zone.y<.05753) {
		vec3 orb = head_position-vec3(sign(p.x)*corneal_centre.x,corneal_centre.yz);
		vec3 lens = normalize(mat3(MODEL_MATRIX)*normalize(orb));
		vec3 glow = mix(DAY_KEY,normalize(wick_at(point,TIME)),sunset);
		vec3 white = mix(vec3(.94,.946,.976),vec3(.97,.827,.72),sunset);
		lit = eye_colour(UV,v,normalize(glow),lens,white,transpose(mat3(MODEL_MATRIX)));
	}
	ALBEDO = lit;
}
