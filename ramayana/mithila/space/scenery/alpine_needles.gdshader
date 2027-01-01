shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform float dawn=.21;
uniform bool winter=false;
#include "res://mithila/space/scenery/meadow_relief.gdshaderinc"
varying vec3 eye;
varying vec3 place;
varying vec3 normal;
varying flat int layer;

void vertex(){
	layer=int(floor(COLOR.a*(255./16.)));
	place=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	if(layer==14){
		VERTEX.y+=(relief(place.xz)-relief(MODEL_MATRIX[3].xz))/length(MODEL_MATRIX[1].xyz);
		float breeze=.016*sin(dot(place.xz,vec2(.831,.361))+TIME*1.74);
		VERTEX.x+=breeze*UV.y*UV.y;
	}else if(layer==13){
		float bend=.011*sin(dot(place.xz,vec2(.263,.314))+TIME*1.41);
		VERTEX.z+=bend*UV.y*UV.y;
	}
	normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	eye=CAMERA_POSITION_WORLD-place;
}

void fragment(){
	vec3 n=normalize(normal);
	vec3 dye=COLOR.rgb;
	float d=length(eye);
	vec3 point=place-vec3(.0,184.,.0);
	vec3 light=normalize(vec3(-.617,.543,.563));
	float strength=abs(dot(n,light));
	float mask=1.;
	if(layer==13){
		vec2 p=point.xz*.494+point.y*vec2(.18,.439);
		vec3 g=texture(noise_map,p*.531).rgb-.5;
		float leaf=abs(UV.x*2.-1.);
		// Tapered tips alternate on either side of the supporting twig.
		float stem=UV.y*7.427-leaf*1.87+.317*g.r;
		float sprays=abs(fract(stem)-.5)*2.;
		float needles=sin(UV.y*157.7-21.6*leaf+g.g*3.411)*(1.-smoothstep(8.,19.,d));
		float tip=smoothstep(.376,.937,leaf);
		mask=1.-tip*(.54*sprays+.45+.23*needles+.37*g.z);
		mask=mix(mask,1.,smoothstep(13.,29.,d)*.73);
		float drape=smoothstep(.17,.791,.94*abs(n.y)+.91*g.r+.217*sprays);
		float snow_line=smoothstep(.041,.493,g.y+.536*g.r+.256*UV.y+(winter?.13:-.09));
		float cover=drape*snow_line;
		dye*=.89+.146*sprays+.121*needles+.276*g.y;
		dye=mix(dye,vec3(.734,.843,.921),cover*.946);
		strength=.34+.628*strength;
	}else if(layer==14){
		float vein=1.-smoothstep(.039,.131,abs(UV.x-.5));
		dye*=.941+.173*vein+.083*UV.y;
		if(winter)dye=mix(dye,vec3(.724,.847,.871),smoothstep(.633,.966,UV.y)*.674);
		strength=.32+.68*strength;
	}else{
		float bark=texture(grain,point.xy*vec2(1.21,.42)+point.z*.861).g;
		dye*=.716+bark*.814;
		strength*=.713;
	}
	vec3 shade=mix(vec3(.447,.576,.716),vec3(.661,.773,.84),dawn);
	vec3 sun=mix(vec3(1.067,.943,.837),vec3(1.244,1.167,.957),dawn);
	vec3 lit=dye*mix(shade,sun,clamp(strength,.0,1.));
	float haze=smoothstep(5.,37.,d);
	ALBEDO=mix(lit,mix(vec3(.287,.317,.444),vec3(.486,.638,.743),dawn),haze*.767);
	ALPHA=mask;
	ALPHA_SCISSOR_THRESHOLD=.437;
}
