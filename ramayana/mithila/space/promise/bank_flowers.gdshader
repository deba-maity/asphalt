shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://mithila/space/promise/air.gdshaderinc"
uniform float dusk = 0.;
varying vec3 colour;
void vertex(){
	vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 view=CAMERA_POSITION_WORLD-world;
	float weight=max(.0,VERTEX.y);
	float wind=sin(dot(world.xz,vec2(.442,.731))+TIME*.903);
	float flutter=sin(dot(world.xz,vec2(1.049,-1.378))+TIME*1.697);
	world+=weight*weight*vec3(.042*wind+.012*flutter,-.006*wind*wind,.018*wind+.014*flutter);
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(world,1.);
	vec3 sun=normalize(vec3(-.364,.743,.561));
	float scatter=pow(max(.0,dot(-normalize(view),sun)),4.);
	float diffuse=dot(axis,sun);
	float direct=.63*max(.0,diffuse)+.35*abs(diffuse);
	float lift=smoothstep(.0,1.03,weight);
	vec3 light=mix(vec3(.32,.416,.524),vec3(.851,.843,.665),lift);
	light+=vec3(.399,.359,.278)*direct;
	light+=vec3(.258,.161,.044)*scatter*lift;
	vec3 hue=mix(COLOR.rgb,INSTANCE_CUSTOM.rgb*COLOR.rgb,COLOR.a);
	vec3 reflected=normalize(sun+normalize(view));
	float wax=pow(abs(dot(axis,reflected)),21.);
	colour=hue*light+vec3(.066,.085,.076)*wax*lift;
	colour*=mix(vec3(1.),vec3(.57,.593,.796),dusk);
	colour=mix(colour,woodland_light(dusk,scatter),woodland_fog(length(view),world.y));
}
void fragment(){ALBEDO=colour;}
