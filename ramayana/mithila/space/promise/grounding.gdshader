shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
#include "res://mithila/space/promise/guest_motion.gdshaderinc"
uniform float recollection=-1.;
uniform sampler2D shapes : filter_linear, repeat_disable;
uniform float house_clock;
uniform float solemn;
uniform float dusk;
uniform bool directed;
uniform sampler2D cover_map : filter_linear, repeat_disable, hint_default_black;
uniform float span=192.;
varying flat float sunlight;
varying flat vec4 weight;
varying flat vec3 cell;
varying vec2 axis;
varying flat vec4 feet;

void vertex(){
	// Match the phase of the visible guest, including holds at either end.
	float seed=fract(INSTANCE_CUSTOM.b);
	float now=local_time(house_clock,seed);
	int task=int(floor(INSTANCE_CUSTOM.g*7.+.5));
	float t=3.*work_cycle(now,solemn,seed,COLOR.g,cos(COLOR.r*6.283185),anticipation(recollection,seed),task,COLOR.b);
	vec3 k=smoothstep(vec3(.0,1.,2.),vec3(1.,2.,3.),vec3(t));
	weight=vec4(1.-k.x,k.x-k.y,k.y-k.z,k.z);
	float angle=INSTANCE_CUSTOM.r*16.;
	cell=vec3(floor(angle),floor(INSTANCE_CUSTOM.g*7.+.5),fract(angle));
	axis=VERTEX.xz;
	float stride=.239*cos(COLOR.r*6.283185)*COLOR.g;
	float theta=INSTANCE_CUSTOM.r*6.283185;
	feet=vec4(mat2(vec2(cos(theta),-sin(theta)),vec2(sin(theta),cos(theta)))*vec2(.139-.041*COLOR.g,stride),COLOR.g,0.);
	vec2 source=(MODEL_MATRIX[3].xz+vec2(.205,-.327))/span+.5;
	sunlight=1.-.814*textureLod(cover_map,source,0.).r;
	vec3 to_guest=MODEL_MATRIX[3].xyz+vec3(.0,1.278,.0)-CAMERA_POSITION_WORLD;
	float forward=dot(to_guest,-INV_VIEW_MATRIX[2].xyz);
	vec3 side=to_guest+INV_VIEW_MATRIX[2].xyz*forward;
	if(length(to_guest)<.69||(directed&&INSTANCE_CUSTOM.b<1.099&&forward<3.24&&forward>-.2&&length(side)<.80))VERTEX=vec3(.0);
}

void fragment() {
	vec2 tile=(axis-vec2(.395,-.619))/vec2(2.44,2.70)+.5;
	vec2 pos=tile+cell.xy;
	vec2 size=vec2(16.,7.);
	vec4 a=texture(shapes,pos/size);
	vec4 b=texture(shapes,(tile+vec2(mod(cell.x+1.,16.),cell.y))/size);
	float figure=dot(weight,mix(a,b,cell.z));
	vec2 foot=axis*vec2(1.2,1.85);
	float core=dot(foot,foot);
	float radius=min(length(axis-feet.xy),length(axis+feet.xy));
	float contact=(1.-smoothstep(.008,.18,core))*(.372-.19*feet.z)+.347*feet.z*(1.-smoothstep(.055,.186,radius));
	float shade=figure*mix(.507*sunlight,.148,dusk);
	ALBEDO=vec3(.068,.046,.041);
	ALPHA=1.-(1.-contact)*(1.-shade);
}
