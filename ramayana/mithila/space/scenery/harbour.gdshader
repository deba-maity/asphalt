shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

// UV.y measures metres offshore from the irregular beach. The first few
// rows hold the wash close to the sand, then open out into deep water.
uniform sampler2D surface_wave : filter_linear_mipmap, repeat_enable;
uniform sampler2D foam_map : source_color, filter_linear_mipmap, repeat_enable;
#include "res://mithila/space/scenery/sea_distance.gdshaderinc"
uniform float dusk = .0;
varying vec3 p;
varying vec3 sight;

void vertex(){
	vec2 deck=VERTEX.xz;
	float wind=dot(deck,vec2(.228,.817))+TIME*1.161;
	float chop=dot(deck,vec2(.743,-.461))+TIME*.811-.781*cos(.53*wind);
	float roll=.081*sin(wind)+.047*cos(chop)+.028*sin(chop+wind*1.281);
	float open_water=smoothstep(.43,9.61,UV.y);
	VERTEX.y+=roll*mix(.44,1.,open_water)-.291*(1.-smoothstep(-1.61,-.493,UV.y));
	p=VERTEX;
	sight=CAMERA_POSITION_WORLD-p;
}

void fragment(){
	float distance_out=length(sight);
	vec3 eye=normalize(sight);
	vec2 drift=vec2(-.013,.023)*TIME;
	vec2 a=texture(surface_wave,p.xz*vec2(.049,.143)+drift).gr-.5;
	vec2 b=texture(surface_wave,p.zx*vec2(.281,-.191)+a*.114+drift*1.342).rg-.5;
	vec2 flow=.782*a+.611*b;
	float chop=textureLod(foam_map,p.xz*vec2(.041,.103)+flow*.071+drift*.732,2.4).g;
	float shore=UV.y+.73*flow.x+.692*sin(p.x*.71+TIME*1.713)+.367*sin(.463*p.x-TIME);
	float shallow=1.-smoothstep(.0,7.316,shore);
	float broken=1.-smoothstep(.247,2.43,shore+chop*.663);
	float foam=broken*smoothstep(.174,.723,chop+.741*abs(flow.y-.814*flow.x));
	float road=(1.-smoothstep(.07,1.46,abs(p.x)-5.14+flow.x))*(1.-smoothstep(181.,189.,p.z));
	vec3 n=normalize(vec3(flow.x,1.,flow.y));
	float edge=pow(1.-clamp(dot(eye,n),.0,1.),3.);
	float sun=pow(max(.0,dot(n,normalize(eye+vec3(-.392,mix(.673,.218,dusk),.716)))),113.);
	vec3 deep=mix(vec3(.031,.221,.261),vec3(.033,.061,.117),dusk);
	vec3 sky=mix(vec3(.694,.782,.794),vec3(.321,.258,.421),dusk);
	vec3 surface=deep+vec3(.123,.247,.183)*shallow*(1.-.612*dusk);
	surface=mix(surface,sky,.419*edge);
	surface*=.514+1.321*chop;
	surface+=vec3(1.,.844,.587)*sun*(.581-.393*dusk);
	surface*=1.-.468*road;
	surface=mix(surface,sky,foam*.893);
	// Keep the same water and sunset as in the crossing sequence. At
	// glancing angles, the two scales of chop fade before they alias.
	vec3 remote=distant_sea(CAMERA_POSITION_WORLD.xz,max(.001,sight.y),-eye,dusk,TIME,.0);
	ALBEDO=mix(surface,remote,.16+.84*smoothstep(51.,142.,distance_out));
}
