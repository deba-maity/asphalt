shader_type spatial;
render_mode unshaded, cull_back;
#include "res://mithila/space/promise/dermis.gdshaderinc"
#include "res://mithila/space/promise/reflection.gdshaderinc"

uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D visibility : filter_linear_mipmap, repeat_disable;

uniform vec3 corneal_centre = vec3(.031,.090,.097);
uniform float eye_radius_scale = 1.;
uniform bool videha = false;
uniform bool princess = false;
uniform vec3 collar_pigment = vec3(0.);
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
	iris = mix(iris, vec3(.067,.033,.022),smoothstep(.251,.349,r));
	iris = mix(vec3(.027,.017,.014),iris,smoothstep(.165-aa,.17+aa,r));
	float height = head_position.y-corneal_centre.y;
	float lid = smoothstep(-.005,.006,height);
	float corners = smoothstep(.004,.0165,abs(abs(head_position.x)-corneal_centre.x));
	float duct = 1.-smoothstep(.012,.025,abs(head_position.x));
	vec3 white = mix(vec3(.555,.491,.439),vec3(.768,.715,.661),1.-smoothstep(.22,.762,r));
	white = mix(white,vec3(.507,.263,.201),duct*.79);
	white *= (1.-.497*lid)*mix(1.,.707,corners);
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
	c += vec3(.98,.941,.869)*(glint*.39 + soft*.202 + window*.796 + second*.36);
	if(princess){
		float iris_mask=1.-smoothstep(.24,.36,r);
		c+=vec3(.97,.827,.643)*iris_mask*(.153*window+.039*pow(sat(-q.y*3.6),2.));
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
	if(princess){
		// Work in the original complexion chart. Lip colour travels with the
		// mouth during consonants and stays off the teeth and mouth lining.
		vec2 lip_uv=vec2(abs(UV.x-.5),UV.y);
		float u=clamp(lip_uv.x/.05,0.,1.);
		float bow=.389+.016*u*u-.003*exp(-pow(abs(u-.231)*6.,2.));
		float edge=.424-.018*u*u;
		float colour=smoothstep(bow-.004,bow+.003,lip_uv.y)*(1.-smoothstep(edge-.004,edge+.005,lip_uv.y));
		colour*=1.-smoothstep(.039,.053,lip_uv.x);
		paint=mix(paint,paint*vec3(1.094,.643,.769),colour*.72);
		// A tapered shadow under the individual brow hairs. UV space keeps
		// it registered to the skin when the brow follows the question.
		float arc_x=clamp((lip_uv.x-.024)/.107,0.,1.);
		float ridge=.248-.012*sin(arc_x*3.4)+.009*pow(arc_x,5.);
		ridge-=.0014*smoothstep(.498,.502,UV.x);
		float radius=.0051*(1.-.58*smoothstep(.42,.99,arc_x));
		float brow=1.-smoothstep(.22,1.21,abs(UV.y-ridge)/radius);
		brow*=smoothstep(.024,.037,lip_uv.x)*(1.-smoothstep(.102,.132,lip_uv.x));
		paint=mix(paint,vec3(.156,.072,.057),.78*brow);
		p=(p-vec3(0.,.002,-.001))/vec3(1.107,1.111,1.074);
		vec2 cheeks=vec2(abs(p.x)-.041,p.y-.059)/vec2(.025,.017);
		paint*=1.+vec3(.055,-.013,.007)*exp(-dot(cheeks,cheeks))*smoothstep(.061,.094,p.z);
	}
	vec3 transfer = (texture(visibility,UV).rgb-vec3(.50196))*2.008;
	float access = sat(length(transfer));
	float join = 1.-smoothstep(-.008,.018,p.y);
	access = mix(access,.90,join);
	vec3 world_bent = mat3(MODEL_MATRIX)*transfer;
	vec3 bent = normalize(mix(n,world_bent/max(length(world_bent),.001),.83*smoothstep(.06,.52,access)*(1.-join)));
	vec2 grain = texture(relief,UV).rg*2.-1.;
	vec3 detail = texture(pores,UV*6.748).rgb-.5;
	vec2 slope = .576*grain+.865*detail.xy;
	vec3 normal = normalize(n+tangent_axis*slope.x+bi_axis*slope.y);
	float front = smoothstep(.074,.107,p.z);
	float central = 1.-smoothstep(.012,.033,abs(p.x));
	float lips = (1.-smoothstep(.004,.010,abs(p.y-.026)))*(1.-smoothstep(.019,.030,abs(p.x)))*front;
	float bridge = central*front*smoothstep(.032,.046,p.y);
	float ear = smoothstep(.064,.078,abs(p.x))*(1.-smoothstep(.012,.027,abs(p.z)));
	float cheek = smoothstep(.016,.034,abs(p.x))*(1.-smoothstep(.045,.061,abs(p.x)));
	cheek *= smoothstep(.041,.069,p.y)*(1.-smoothstep(.072,.087,p.y))*front;
	float oil = .286+.378*bridge+.59*lips+.198*cheek+.36*detail.z;
	oil *= smoothstep(.18,.46,paint.r)*(1.-smoothstep(.78,.94,paint.r));
	float fine = dot(normal-n,DAY_KEY);
	paint *= 1.+.23*fine+.136*detail.z;
	if(princess){
		// Broad reflected light above the courtyard floor softens the
		// shadow below the orbital rim, particularly in the evening.
		float socket=smoothstep(.048,.072,p.y)*(1.-smoothstep(.087,.108,p.y))*front;
		access=mix(access,max(.82,access),socket*.49);
	}
	vec3 lit = dermis(paint,n,bent,normal,v,point,access,oil,ear,TIME);
	if(princess){
		vec3 bounce=vec3(1.,.859,.71)*(.053+(wedding_fire?.149:.238)*sunset);
		lit+=paint*bounce*smoothstep(-.016,.032,p.y)*(.5+.5*sat(dot(n,v)));
	}
	if (UV.x<-.9) {
		// A narrow patch of reflected light from the lip on the incisal edge.
		// The gum and the unlit back of the arch stay in the mouth's shadow.
		vec3 primary = normalize(mix(DAY_KEY,normalize(wick_at(point,TIME)),sunset));
		float glass = pow(sat(dot(n,normalize(v+primary))),31.);
		vec3 ivory = mix(vec3(.67,.595,.53),vec3(.726,.534,.386),sunset);
		vec3 enamel = mix(vec3(.129,.061,.053),ivory,pow(sat(UV.y),.665));
		enamel *= .692 + .216*sat(dot(n,primary))+.18*sat(dot(n,v));
		lit = UV.x< -1.72 ? vec3(.138,.052,.043) : enamel + .119*glass*UV.y;
	} else if (UV.x<-.1) {
		// Actual lid margins, including a narrow meniscus that moves in a blink.
		vec3 lashes = mix(vec3(.204,.112,.078),vec3(.068,.038,.029),UV.y);
		float wet = pow(sat(dot(v,n)),5.);
		vec3 tear = mix(vec3(.249,.102,.081),vec3(.582,.393,.285),wet*UV.y);
		float line = sat(dot(normalize(v+DAY_KEY),n));
		tear += vec3(.285,.232,.187)*pow(line,39.)*UV.y;
		lit = UV.x<-.4 ? tear : lashes;
		if (UV.x>-.4 && UV.x<-.306) {
			// Brow filaments rise above the pigment and turn with the ridge.
			vec3 hair = mix(vec3(.274,.157,.099),vec3(.079,.047,.032),UV.y);
			lit = hair*(.76+.51*sat(dot(n,DAY_KEY)))+line*line*vec3(.024,.019,.014);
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
