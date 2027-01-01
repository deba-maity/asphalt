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
	// Keep the angular extent independent of the camera clip plane.
	sight=dome_direction(VERTEX,UV.y);
	vec4 p=PROJECTION_MATRIX*VIEW_MATRIX*vec4(sight,0.);
	p.z=p.w*(CLIP_SPACE_FAR+.00001);
	POSITION=p;
}
void fragment(){
	vec3 ray=normalize(sight);
	vec3 sky=terrain ? cloud_light(ray,sunset,.14) : valley(painting,ray,sunset,wilderness,.14);
	ALBEDO=weather(sky,ray,sunset,.0,CAMERA_POSITION_WORLD.xz);
}
