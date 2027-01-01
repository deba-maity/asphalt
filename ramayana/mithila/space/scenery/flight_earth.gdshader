shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://mithila/space/scenery/flight_light.gdshaderinc"

// These three textures supply scalar height, stain and roughness values.
// Sample their individual channels as data on both renderers.
uniform sampler2D stone : filter_linear_mipmap, repeat_enable;
uniform sampler2D earth : filter_linear_mipmap, repeat_enable;
uniform sampler2D mineral : filter_linear_mipmap, repeat_enable;
uniform float dusk = 0.;
uniform float clock = 0.;
uniform float sea_level = 184.;
uniform bool highland = false;
uniform bool divide = false;
uniform vec3 pavilion = vec3(0.,0.,0.);
varying vec3 position;
varying vec3 slope;
varying vec3 eye;
varying flat int geology;

void vertex(){
	position=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	eye=CAMERA_POSITION_WORLD-position;
	position.y-=sea_level;
	slope=MODEL_NORMAL_MATRIX*NORMAL;
	geology=int(floor(COLOR.a*(255./16.)));
}

// Three ridges share a sun and a weathered granite surface. The far
// skyline has shallower colour contrast and catches light along its rim.
vec3 cliffside(vec3 n,vec3 sun,vec3 v,float h,vec2 p,float grain,float mineral_cut,vec3 pigment,float sky){
	float d=length(eye);
	float key=dot(n,sun);
	vec2 wall=abs(n.x)>abs(n.z)?position.zy:position.xy;
	float axis=.093*p.x+.209*p.y;
	vec2 ramp=vec2(wall.x+.371*h,1.171*h+axis);
	float blocks=(texture(mineral,ramp*.137).r-.517)*2.76;
	float tilt=texture(earth,ramp*.048+blocks*.331).g-.443;
	float cracks=texture(stone,ramp*vec2(.153,.441)+tilt*.337).g-.501;
	float joint=h*.717+axis+3.17*blocks+1.271*tilt+2.13*cracks;
	float step_width=max(.003,fwidth(joint));
	float wear=1.-smoothstep(.213,.931,step_width);
	float seam=(1.-smoothstep(.0,.096+step_width,abs(fract(joint)-.516)))*wear;
	float flake=smoothstep(-.107,.162,blocks+.931*cracks+.719*tilt);
	float slope_light=smoothstep(-.651,.923,key+1.117*grain+.634*cracks);
	float roots=clamp(sky,.26,1.);
	if(geology==12 || geology==3)roots=.881;
	float shade_level=mix(.567,1.,roots);
	float cover=smoothstep(.413,.978,n.y+1.21*blocks+2.013*tilt+cracks);
	if(geology==12)cover*=.166;
	vec3 cliff=mix(vec3(.147,.156,.192),vec3(.486,.418,.336),flake);
	cliff*=.962+.711*cracks+.617*blocks+.823*mineral_cut-.29*seam;
	vec3 green=mix(vec3(.091,.211,.147),vec3(.379,.441,.179),
		smoothstep(-.142,.116,1.16*grain+.83*blocks+2.124*tilt));
	vec3 rock=mix(cliff,green,cover);
	rock*=mix(vec3(1.),pigment*1.73,.581);
	if(geology==3)rock=pigment*vec3(.694,.629,.591);
	if(!divide){
		float waterline=smoothstep(.069,.732,h+tilt+.363*grain);
		rock=mix(vec3(.091,.136,.129),rock,waterline);
	}
	vec3 air=mix(vec3(.662,.769,.763),vec3(.416,.433,.513),dusk);
	// Within the hollows, blue shadow and scattered light stay visible
	// through the mist. Keep the near ridge darker than the rear one.
	float basin=1.-smoothstep(4.,20.,h+1.239*blocks+1.811*tilt);
	float haze=.037+.363*smoothstep(23.,107.,d);
	if(divide){
		bool far=geology==14;
		vec3 blue=mix(vec3(.042,.086,.139),vec3(.366,.444,.489),slope_light);
		float edge_light=smoothstep(13.,28.,h+3.471*blocks+tilt)*max(.0,key);
		blue+=vec3(.189,.156,.151)*edge_light;
		blue*=.967+2.171*blocks+1.37*cracks;
		rock=mix(rock,blue,far?.864:.651);
		haze=(far?.399:.151)+.251*basin+.21*smoothstep(38.,129.,d);
	}
	vec3 warm=mix(vec3(.611,.683,.762),vec3(1.319,1.204,1.041),slope_light);
	vec3 cool=mix(vec3(.387,.449,.597),vec3(1.031,.751,.712),slope_light);
	vec3 light=rock*mix(warm,cool,dusk)*shade_level;
	float rim=pow(clamp(dot(-v,sun),.0,1.),4.);
	air+=vec3(.219,.146,.073)*rim;
	return mix(light,air,haze);
}

vec3 riverbed(vec3 n,vec3 sun,vec3 v,float h,vec2 p,float grass,float scar,vec3 pigment,vec2 mask){
	vec2 wall=abs(n.x)>abs(n.z)?position.zy:position.xy;
	float cut=texture(stone,wall*vec2(.169,.473)).g-.501;
	float rock=(texture(mineral,wall*vec2(.346,.226)).r-.517)*2.27;
	float stain=texture(earth,p*.039).g-.437;
	float fine=texture(stone,p*.917).g-.501;
	float shelf=smoothstep(.271,.686,n.y+cut*.553+stain*.914);
	float turf=smoothstep(.531,.889,n.y+grass*.974+stain*.839+fine*.417);
	float tide=grass*.81+.081*sin(.92*p.x+.359*p.y+clock*1.474);
	float sand=1.-smoothstep(.174,.617,h+tide+scar*.481);
	float graze=clamp(.471+3.83*stain+2.657*grass+1.521*fine,.0,1.);
	vec3 leaves=mix(vec3(.102,.252,.124),vec3(.523,.567,.183),graze);
	float hummock=texture(earth,p*.471+stain*.087).b-.261;
	leaves*=.938+1.974*hummock+.728*scar;
	vec3 dune=vec3(.757,.613,.407)*(1.+1.036*fine+1.439*scar+.881*grass);
	vec3 bluff=mix(vec3(.229,.211,.218),vec3(.543,.413,.291),shelf);
	float bed=h*1.07+sin(.611*p.x-.541*p.y)+cut*2.891+rock*1.526;
	float band=fwidth(bed);
	float seam=(1.-smoothstep(.015,.084+band,abs(fract(bed)-.427)))*(1.-smoothstep(.231,.756,band));
	bluff*=.917+1.237*cut+1.241*rock-.181*seam+.774*scar;
	vec3 ground=mix(bluff,leaves,turf);
	ground=mix(ground,dune,sand*(.48+.52*shelf));
	float track=smoothstep(.09,.82,mask.x+grass*1.276+scar*.687);
	ground=mix(ground,dune*vec3(.837,.781,.636),track);
	// Keep a little of the soft contact under the leaf planes. Direct
	// exposure now follows the actual shadows of the trunks and eaves.
	ground*=mix(pigment,vec3(1.),.237)*mix(mapped?.671:.29,1.,mask.y);
	float wet=1.-smoothstep(.017,.382,h+tide+fine*.61+scar*.661);
	ground*=1.-.43*wet;
	ground+=vec3(.071,.238,.216)*wet*(.97+1.391*scar);
	float direct=smoothstep(-.711,.903,dot(n,sun)+grass*.74+scar*.421);
	vec3 mood=mix(vec3(.589,.604,.737),vec3(1.263,1.157,.994),direct);
	vec3 evening=mix(vec3(.328,.389,.517),vec3(.964,.681,.53),direct);
	vec3 result=ground*mix(mood,evening,dusk);
	vec3 grains=normalize(n+vec3(1.786*fine+.44*scar,.0,.891*grass+2.61*hummock));
	float flash=max(.0,dot(grains,normalize(v+sun)));
	result+=vec3(.177,.154,.089)*pow(flash,41.)*wet;
	if(mapped)result*=daylight(site(p).rg);
	vec2 s=p-pavilion.xy;
	float shadow=1.-smoothstep(.074,1.931,length(max(abs(s)-vec2(3.434,4.418),vec2(.0))));
	result*=1.-.528*shadow*pavilion.z;
	vec3 air=mix(vec3(.687,.799,.781),vec3(.379,.341,.454),dusk);
	float veil=.617*smoothstep(28.,101.,length(eye));
	return mix(result,air,veil);
}

void fragment(){
	vec3 n=normalize(slope);
	vec3 v=normalize(eye);
	vec3 sun=normalize(vec3(-.485,mix(.741,.511,dusk),.691));
	vec2 p=position.xz;
	float h=position.y;
	float grass=texture(earth,p*.207).r-.633;
	float scar=(texture(mineral,p*.513).g-.508)*2.17;
	if(highland){
		ALBEDO=cliffside(n,sun,v,h,p,grass,scar,COLOR.rgb,UV.y);
	}else{
		ALBEDO=riverbed(n,sun,v,h,p,grass,scar,COLOR.rgb,UV);
	}
}
