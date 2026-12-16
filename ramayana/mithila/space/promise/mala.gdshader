shader_type spatial;
render_mode unshaded,cull_back;
#include "res://mithila/space/promise/lamplight.gdshaderinc"
#include "res://mithila/space/promise/occluders.gdshaderinc"

uniform sampler2D seed_relief : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 normal_axis;
varying vec3 cross_axis;
varying vec3 grain_axis;
varying vec3 eye_ray;
varying vec3 evening;

uniform bool court=false;
void vertex() {
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	cross_axis=MODEL_NORMAL_MATRIX*TANGENT;
	grain_axis=MODEL_NORMAL_MATRIX*BINORMAL;
	eye_ray=CAMERA_POSITION_WORLD-p;
	evening=vec3(1.);
	if (sunset>.001) evening=lit_at_dusk(p,normal_axis,normalize(eye_ray),TIME,.26);
	vec2 lit=actor_light(p,normal_axis,1.);
	evening*=sqrt(lit.x)*(.62+.38*lit.y);
}

void fragment() {
	vec3 seed=texture(seed_relief,UV).rgb;
	float distant=smoothstep(.22,.841,length(fwidth(normal_axis)));
	vec3 n=normalize(normal_axis+mix(1.61,.52,distant)*(cross_axis*(seed.r-.5)+grain_axis*(seed.g-.5)));
	vec3 v=normalize(eye_ray);
	vec3 sun=normalize(vec3(-.46,.72,.55));
	float age=clamp(.53*COLOR.g+.67*seed.b-.06,0.,1.);
	float a=COLOR.r;
	vec3 red=mix(vec3(.172,.067,.033),vec3(.566,.259,.099),age);
	float key=smoothstep(-.52,.95,dot(n,sun));
	vec3 sky=vec3(.086,.056,.034)*max(dot(n,normalize(vec3(.56,.62,-.61))),0.);
	float glint=pow(max(dot(n,normalize(sun+v)),0.),mix(17.,3.9,distant))*(1.-.64*distant);
	vec3 polish=vec3(.213,.148,.081)*(glint+.28*pow(1.-clamp(dot(n,v),.0,1.),3.));
	vec3 grain=red*(.53+.59*key)*(.7+.47*seed.b)+sky+polish;
	vec3 broad=vec3(.352,.185,.104)*(.84+.28*age);
	if(court){
		vec3 smooth_n=normalize(normal_axis);
		float ndh=max(dot(smooth_n,normalize(sun+v)),.0);
		float gloss=pow(ndh,38.);
		float pearl=.31+.69*smoothstep(-.61,.82,dot(smooth_n,sun));
		vec3 cream=vec3(.936,.852,.657)*(.33+.67*pearl);
		vec3 gold=vec3(.917,.618,.232)*(.226+.668*pearl);
		vec3 gem=vec3(.027,.311,.231)*(.66+.49*pearl);
		vec3 body=mix(gold,cream,smoothstep(.35,.62,COLOR.g));
		body=mix(body,gem,1.-smoothstep(.117,.232,COLOR.g));
		grain=body+vec3(.578,.497,.378)*gloss+.063*glint;
		broad=body;
	}
	ALBEDO=evening*mix(grain,broad,distant*.48)*(.12+.88*a);
}
