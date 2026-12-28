shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://mithila/space/skylight.gdshaderinc"
uniform float sunset=0.;
uniform bool wilderness=false;
uniform bool terrain=false;
uniform sampler2D painting:source_color,filter_linear_mipmap,repeat_disable;
varying vec3 sight;

void vertex(){
	// Keep the angular extent independent of the camera clip plane.
	sight=vec3(VERTEX.x,mix(476.,-69.,UV.y),VERTEX.z);
	vec4 p=PROJECTION_MATRIX*VIEW_MATRIX*vec4(sight,0.);
	p.z=p.w*(CLIP_SPACE_FAR+.00001);
	POSITION=p;
}
void fragment(){
	if(terrain) ALBEDO=cloud_light(normalize(sight),sunset,.14);
	else ALBEDO=valley(painting,normalize(sight),sunset,wilderness,.14);
}
