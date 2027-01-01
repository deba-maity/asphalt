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

// Running lotus border on the threshold. Work in the slab's coordinates
// so the joints that interrupt each bloom are the ones in the stone.
float groove(float v,float width,float px) {
	return 1.-smoothstep(max(0.,width-px),width+px,abs(v));
}
void fragment(){
	vec2 p=world_pos.xz;
	vec2 shade=texture(canopy,.5+(p-vec2(.0,64.))/40.).rg;
	vec3 n=normalize(cross(dFdx(world_pos),dFdy(world_pos))+vec3(.00001));
	vec2 uv=abs(n.y)>.41?p:vec2(p.x+.37*p.y,world_pos.y);
	vec3 grain=texture(block,uv*.422).rgb;
	vec3 silt=texture(earth,uv*.18+vec2(.25,.0)).rgb;
	float veins=texture(earth,vec2(uv.x*.16+uv.y*.12,uv.y*.43)).r;
	float wear=smoothstep(.43,.71,veins+.37*grain.r);
	float terrace=smoothstep(.04,.34,world_pos.y);
	float grit=smoothstep(.44,.71,silt.r*.76+grain.g*.61);
	vec3 stone=mix(.44*tint+.57*grain,.39*tint+silt*.47,wear);
	stone*=mix(vec3(.63,.76,.65),vec3(1.02,.993,.943),grit*.72+terrace*.28);

	float px=clamp(length(fwidth(p))*.48,.003,.086);
	float z=mod(p.y-58.71,.88)-.44;
	float hem=abs(p.x+4.07);
	float joint=groove(abs(z)-.44,.012,px);
	vec2 q=vec2(hem-.221,z);
	float angle=atan(q.y,q.x+.0001);
	float r=length(q);
	float bloom=groove(r-.108-.041*cos(8.*angle),.007,px)+groove(r-.034,.009,px);
	float band=groove(hem-.438,.017,px)+groove(hem-.061,.011,px);
	float ink=clamp(.57*bloom+.84*band,.0,1.)*(1.-smoothstep(.015,.081,px));
	stone=mix(stone,vec3(.471,.196,.091)*(.642+grain.r),ink*terrace);
	stone*=.936+.154*veins-.21*joint;
	vec3 sun=mix(vec3(1.08,1.032,.976),vec3(.478,.548,.636),shade.r);
	ALBEDO=stone*sun*(1.-.581*shade.g)*crossing_light();
}
