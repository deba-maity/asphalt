shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled;
#include "res://mithila/space/promise/air.gdshaderinc"

uniform sampler2D soil:source_color,filter_linear_mipmap,repeat_enable;
uniform float evening=.0;
varying vec3 gain;
varying vec3 air;
varying float earth_height;

void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 ray=p-CAMERA_POSITION_WORLD;
	float sun=max(.0,dot(normalize(ray),normalize(vec3(-.364,.743,.561))));
	float night=min(1.,evening*1.256);
	earth_height=p.y;
	float haze=woodland_fog(length(ray),p.y);
	// Small openings and thin mist in the gullies between the stands.
	float opening=.5+.5*cos(p.x*.59+.33*p.z)*sin(.32*p.z+.15*p.x);
	float basin=1.-smoothstep(.36,5.4,p.y);
	haze*=.87+.14*basin+.105*(opening-.5);
	air=haze*woodland_light(night,pow(sun,5.));
	vec3 shadow=vec3(.139,.234,.168);
	vec3 moss=mix(shadow,vec3(.473,.512,.274),smoothstep(-.62,5.4,p.y));
	float sunward=max(.0,dot(NORMAL,normalize(vec3(-.474,.68,.578))));
	float direct=sunward*(.42+.58*opening);
	float grass=smoothstep(.51,.97,NORMAL.y);
	moss=mix(vec3(.307,.251,.201),moss,.57+.43*grass);
	moss*=.49+.78*direct+.216*opening;
	moss+=vec3(.071,.043,.012)*smoothstep(.63,.93,direct);
	moss=mix(moss,vec3(.267,.203,.133),COLOR.r*(1.-COLOR.a)*.92);
	gain=moss*mix(vec3(1.),vec3(.529,.584,.748),night)*(1.-haze);
}

void fragment(){
	vec3 stones=texture(soil,UV*.125).rgb;
	vec3 grass=texture(soil,UV*.036).rgb;
	float wet=1.-smoothstep(-.08,.33,earth_height+.44*(stones.g-.48));
	vec3 broken=.182+stones*1.116+grass*.941;
	vec3 dry=gain*broken;
	ALBEDO=air+mix(dry,dry*vec3(.49,.59,.711)+vec3(.024,.037,.042),wet);
}
