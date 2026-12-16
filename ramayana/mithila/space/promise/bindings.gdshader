shader_type spatial;
render_mode unshaded,cull_back;

#include "res://mithila/space/promise/lamplight.gdshaderinc"
#include "res://mithila/space/promise/reflection.gdshaderinc"
#include "res://mithila/space/promise/occluders.gdshaderinc"

uniform sampler2D trim : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 warp;
varying vec3 weft;
varying vec3 normal_axis;
varying vec3 eye;
varying vec3 exposure;

void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	warp=normalize(MODEL_NORMAL_MATRIX*TANGENT);
	weft=normalize(MODEL_NORMAL_MATRIX*BINORMAL);
	eye=CAMERA_POSITION_WORLD-p;
	exposure=vec3(1.);
	if(sunset>.001)exposure=lit_at_dusk(p,normal_axis,normalize(eye),TIME,.51);
	vec2 lit=actor_light(p,normal_axis,1.);
	exposure*=sqrt(lit.x)*(.65+.35*lit.y);
}

void fragment(){
	vec3 thread=texture(trim,UV).rgb;
	vec2 tilt=(thread.rg-.5)*1.27;
	vec3 n=normalize(normal_axis+tilt.x*warp+tilt.y*weft);
	vec3 v=normalize(eye);
	vec3 sun=normalize(vec3(-.46,.72,.55));
	float key=smoothstep(-.54,.87,dot(n,sun));
	float rim=pow(1.-clamp(dot(v,n),.0,1.),3.);
	float shine=max(dot(n,normalize(sun+v)),0.);
	float hem=step(.50,UV.y);
	vec3 base=mix(vec3(.259,.083,.041),vec3(.38,.072,.052),hem);
	vec3 silk=base*(.62+.51*key)+vec3(.114,.069,.037)*(pow(shine,12.)+.8*rim);
	vec3 r=reflect(-v,n);
	vec3 room=nearby_light(r);
	vec3 gilt=vec3(.969,.641,.249)*(.18+.34*key+.62*room);
	gilt+=vec3(.599,.475,.313)*pow(shine,29.)+rim*vec3(.154,.119,.074);
	float foil=clamp(thread.b*1.15,.0,1.);
	ALBEDO=exposure*mix(silk,gilt,foil)*(.17+.91*COLOR.r);
}
