shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, world_vertex_coords;

uniform bool winter=false;
#include "res://mithila/space/scenery/meadow_relief.gdshaderinc"

void vertex(){
	VERTEX.y=184.+relief(VERTEX.xz)+.018;
}
void fragment(){
	vec2 q=UV*2.-1.;
	float d=dot(q,q);
	float soft=(1.-smoothstep(.0,1.,d))*(1.-smoothstep(.0,1.43,d));
	float core=1.-smoothstep(.0,.177,d);
	float distance_fade=1.-smoothstep(18.,35.,-VERTEX.z);
	ALBEDO=vec3(.074,.081,.163);
	ALPHA=(.317*soft+.209*core)*distance_fade;
}
