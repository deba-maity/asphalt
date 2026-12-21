shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled;
#include "res://mithila/space/promise/air.gdshaderinc"

uniform sampler2D soil:source_color,filter_linear_mipmap,repeat_enable;
uniform float evening=.0;
varying vec3 gain;
varying vec3 air;

void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 ray=p-CAMERA_POSITION_WORLD;
	float sun=max(.0,dot(normalize(ray),normalize(vec3(-.364,.743,.561))));
	float night=min(1.,evening*1.256);
	float haze=woodland_fog(length(ray),p.y);
	air=haze*woodland_light(night,pow(sun,5.));
	vec3 shadow=vec3(.235,.311,.23);
	vec3 moss=mix(shadow,vec3(.436,.47,.259),smoothstep(.04,6.31,p.y));
	gain=moss*mix(vec3(1.),vec3(.529,.584,.748),night)*(1.-haze);
}

void fragment(){
	vec3 stones=texture(soil,UV*.125).rgb;
	vec3 grass=texture(soil,UV*.036).rgb;
	ALBEDO=air+gain*(.36+stones*.79+grass*.82);
}
