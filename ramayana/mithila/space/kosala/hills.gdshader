shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://mithila/space/skylight.gdshaderinc"
#include "res://mithila/space/weather.gdshaderinc"
uniform float sunset=0.;
uniform bool wilderness=false;
uniform bool terrain=false;
uniform sampler2D painting:source_color,filter_linear_mipmap,repeat_disable;
varying vec3 sight;
void vertex(){
	sight=dome_direction(VERTEX,UV.y);
	vec4 p=PROJECTION_MATRIX*VIEW_MATRIX*vec4(sight,0.);
	p.z=p.w*(CLIP_SPACE_FAR+.00001);
	POSITION=p;
}
void fragment(){
	vec3 ray=normalize(sight);
	vec3 sky=terrain ? cloud_light(ray,sunset,.16) : valley(painting,ray,sunset,wilderness,.16);
	sky=weather(sky,ray,sunset,.0,CAMERA_POSITION_WORLD.xz);
	float mist=(1.-smoothstep(-.092,.17,ray.y))*(wilderness?.118:.047);
	ALBEDO=mix(sky,mix(vec3(.726,.836,.814),vec3(.294,.258,.372),sunset),mist);
}
