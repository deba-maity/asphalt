shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://mithila/space/skylight.gdshaderinc"

uniform float evening = 0.;
uniform float clock = 0.;
varying vec3 ray;
void vertex(){
	ray=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-CAMERA_POSITION_WORLD;
}
void fragment(){
	vec3 d=normalize(ray);
	// In an elevated view the far waterline sits below the level gaze.
	float high_view=smoothstep(17.,33.,CAMERA_POSITION_WORLD.y-184.);
	d=normalize(d+vec3(.0,.282*high_view,.0));
	float band=smoothstep(-.02,.56,d.y);
	vec3 horizon=mix(vec3(.694,.799,.786),vec3(.362,.259,.402),evening);
	vec3 high=mix(vec3(.155,.437,.658),vec3(.051,.064,.176),evening);
	vec3 sky=mix(horizon,high,band);
	// Bring the campaign sky down toward the strait, keeping the
	// waterline and fog colour continuous throughout a flight.
	vec3 clouds=cloud_light(normalize(d+vec3(.012*sin(clock*.019),.086,.0)),evening,.17);
	ALBEDO=mix(sky,clouds,.93*smoothstep(-.013,.095,d.y));
}
