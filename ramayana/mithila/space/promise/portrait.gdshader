shader_type spatial;
render_mode unshaded, cull_back;
#include "res://mithila/space/promise/dermis.gdshaderinc"
#include "res://mithila/space/promise/reflection.gdshaderinc"

uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D visibility : filter_linear_mipmap, repeat_disable;

uniform vec3 corneal_centre = vec3(.031,.090,.097);
uniform float eye_radius_scale = 1.;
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
	float fibres = .028*sin(angle*37.+4.*r) + .019*sin(angle*63.-r*8.);
	fibres *= 1.-smoothstep(.018,.049,aa);
	vec3 iris = mix(vec3(.083,.048,.028),vec3(.274,.152,.074),smoothstep(-.135,.19,q.y));
	iris += vec3(1.,.714,.354)*fibres;
	iris = mix(iris, vec3(.067,.033,.022),smoothstep(.242,.337,r));
	iris = mix(vec3(.027,.017,.014),iris,smoothstep(.165-aa,.17+aa,r));
	float lid = smoothstep(-.006,.006,head_position.y-corneal_centre.y);
	float duct = 1.-smoothstep(.012,.025,abs(head_position.x));
	vec3 white = mix(vec3(.555,.491,.439),vec3(.768,.715,.661),1.-smoothstep(.22,.762,r));
	white = mix(white,vec3(.507,.263,.201),duct*.79);
	white *= .93-.46*lid;
	vec3 c = mix(iris,white,smoothstep(.349-aa,.363+aa,r));
	vec3 reflect_dir = reflect(-eye,cornea);
	float dome = smoothstep(.08,.57,reflect_dir.y);
	float glint = smoothstep(.964,.999,dot(reflect_dir,light));
	float soft = pow(sat(dot(reflect_dir,normalize(eye+vec3(-.28,.19,.07)))),77.);
	// A broad source on the camera side remains visible behind the upper lid
	// even when the sun passes behind the performer. Project onto the cornea.
	vec3 local_eye = normalize(to_head*eye);
	vec3 local_light = normalize(to_head*light);
	vec2 centre = vec2(.069,-.012) + vec2(1.,-1.)*(.123*local_eye.xy+.061*local_light.xy);
	float spec_r = length((q-centre)*vec2(1.,1.38));
	float window = 1.-smoothstep(.022,.055+aa*.38,spec_r);
	float second = 1.-smoothstep(.011,.028+aa*.30,length(q-centre-vec2(-.095,.013)));
	c *= contact;
	vec3 reflected=nearby_light(reflect_dir);
	float fresnel=.052+.21*pow(1.-sat(dot(cornea,eye)),3.);
	float moisture=1.-.69*lid;
	c += (.059*vec3(.68,.83,1.)*dome+reflected*(.071+.122*dome+fresnel))*moisture;
	c += vec3(.98,.941,.869)*(glint*.49 + soft*.28 + window*.862 + second*.454);
	return c;
}

void fragment() {
	vec3 paint = texture(pigment, UV).rgb;
	if(collar_pigment.r>.0){
		paint=mix(collar_pigment,paint,smoothstep(.02,.98,COLOR.r));
	}
	vec3 v = normalize(view_direction);
	vec3 n = normalize(macro_normal);
	vec3 p = head_position;
	vec3 transfer = (texture(visibility,UV).rgb-vec3(.50196))*2.008;
	float access = sat(length(transfer));
	float join = 1.-smoothstep(-.008,.018,p.y);
	access = mix(access,.90,join);
	vec3 world_bent = mat3(MODEL_MATRIX)*transfer;
	vec3 bent = normalize(mix(n,world_bent/max(length(world_bent),.001),.83*smoothstep(.06,.52,access)*(1.-join)));
	vec2 grain = texture(relief,UV).rg*2.-1.;
	vec3 detail = texture(pores,UV*6.748).rgb-.5;
	vec2 slope = .41*grain+.862*detail.xy;
	vec3 normal = normalize(n+tangent_axis*slope.x+bi_axis*slope.y);
	float front = smoothstep(.074,.107,p.z);
	float central = 1.-smoothstep(.012,.033,abs(p.x));
	float lips = (1.-smoothstep(.004,.010,abs(p.y-.026)))*(1.-smoothstep(.019,.030,abs(p.x)))*front;
	float bridge = central*front*smoothstep(.032,.046,p.y);
	float ear = smoothstep(.064,.078,abs(p.x))*(1.-smoothstep(.012,.027,abs(p.z)));
	float oil = .34+.42*bridge+.49*lips+.36*detail.z;
	oil *= smoothstep(.18,.46,paint.r)*(1.-smoothstep(.78,.94,paint.r));
	float fine = dot(normal-n,DAY_KEY);
	paint *= 1.+.227*fine+.111*detail.z;
	vec3 lit = dermis(paint,n,bent,normal,v,point,access,oil,ear,TIME);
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
		vec3 lashes = mix(vec3(.183,.105,.067),vec3(.052,.027,.021),UV.y);
		float wet = pow(sat(dot(v,n)),5.);
		vec3 tear = mix(vec3(.249,.102,.081),vec3(.582,.393,.285),wet*UV.y);
		lit = UV.x<-.4 ? tear : lashes;
	}
	vec2 eye_zone = abs(UV-vec2(.26355,.9324));
	if (eye_zone.x<.05641 && eye_zone.y<.05753) {
		vec3 orb = p-vec3(sign(p.x)*corneal_centre.x,corneal_centre.yz);
		vec3 lens = normalize(mat3(MODEL_MATRIX)*normalize(orb));
		vec3 glow = mix(DAY_KEY,normalize(wick_at(point,TIME)),sunset);
		vec3 white = mix(vec3(.94,.946,.976),vec3(.97,.827,.72),sunset);
		lit = eye_colour(UV,v,normalize(glow),lens,white,transpose(mat3(MODEL_MATRIX)));
	}
	ALBEDO = lit;
}
