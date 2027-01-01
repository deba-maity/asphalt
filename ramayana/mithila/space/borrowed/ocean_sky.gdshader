shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://mithila/space/skylight.gdshaderinc"
#include "res://mithila/space/weather.gdshaderinc"

uniform float evening = 0.;
uniform float clock = 0.;
uniform sampler2D foam_map : source_color, filter_linear_mipmap, repeat_enable;
uniform float ocean_height = 184.;
uniform float distance_run = 0.;
#include "res://mithila/space/scenery/sea_distance.gdshaderinc"
varying vec3 ray;
void vertex(){
	ray=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-CAMERA_POSITION_WORLD;
}
void fragment(){
	vec3 d=normalize(ray);
	if(ocean_view && d.y<.0){
		ALBEDO=distant_sea(CAMERA_POSITION_WORLD.xz,CAMERA_POSITION_WORLD.y-ocean_height,
			d,evening,clock,distance_run);
	}else{
		// Keep the existing height correction on inland mountain stages.
		if(!ocean_view){
			float high_view=smoothstep(17.,33.,CAMERA_POSITION_WORLD.y-184.);
			d=normalize(d+vec3(.0,.282*high_view,.0));
		}
		vec3 clouds=cloud_light(normalize(d+vec3(.013*sin(clock*.019),.051,.0)),evening,.17);
		vec2 place=CAMERA_POSITION_WORLD.xz-vec2(.0,distance_run);
		clouds=weather(clouds,d,evening,.0,place);
		float haze=smoothstep(.0,ocean_view?.074:.137,d.y);
		ALBEDO=mix(sea_air(evening,d.xz),clouds,haze);
	}
}
