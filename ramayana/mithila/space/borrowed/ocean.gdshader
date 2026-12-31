shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://mithila/space/scenery/sea.gdshaderinc"

varying vec3 at;
varying vec3 sight;
varying vec3 geom;
varying float crest;
varying vec2 uv_run;

void vertex(){
	uv_run=VERTEX.xz-vec2(0.,distance_run);
	vec3 gradient;
	crest=tide_at(uv_run,gradient);
	geom=gradient;
	VERTEX.y+=crest;
	at=VERTEX;
	sight=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
	ALBEDO=water_surface(at.xz,sight,geom,crest,uv_run);
}
