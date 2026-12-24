shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled;
#include "res://mithila/space/promise/ford_shadow.gdshaderinc"

uniform sampler2D block : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D earth : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D canopy : filter_linear_mipmap,repeat_disable;
varying vec3 world_pos;
varying vec3 tint;

void vertex(){
	world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	projected=project_shadow(world_pos);
	tint=COLOR.rgb;
}

void fragment(){
	vec2 p=world_pos.xz;
	vec3 grain=texture(block,p*.42).rgb;
	vec3 silt=texture(earth,p*.18+vec2(.25,.0)).rgb;
	float veins=texture(earth,vec2(p.x*.16+p.y*.12,p.y*.43)).r;
	float cloud=texture(canopy,vec2(.5)+vec2(p.x,-p.y)/vec2(104.,164.)).r;
	float wear=smoothstep(.43,.71,veins+.37*grain.r);
	float terrace=smoothstep(.04,.34,world_pos.y);
	float grit=smoothstep(.44,.71,silt.r*.76+grain.g*.61);
	vec3 stone=mix(.44*tint+.57*grain,.39*tint+silt*.47,wear);
	stone*=mix(vec3(.63,.76,.65),vec3(1.02,.993,.943),grit*.72+terrace*.28);
	stone*=.82+.17*cloud+.13*veins;
	ALBEDO=stone*crossing_light();
}
