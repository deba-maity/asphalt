shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, world_vertex_coords;

// Project a soft footprint in the direction of the district key light.
// The material is shared only between plants standing on this ground plane.
uniform float floor_height = -.003;
uniform bool on_ledge = false;
uniform bool side_street = false;
uniform float edge = 180.;
varying float density;

void vertex(){
	float support=on_ledge?MODEL_MATRIX[3].y:0.;
	VERTEX.xz+=(VERTEX.y-support)*vec2(.49,-.755);
	VERTEX.y=floor_height+support;
	density=COLOR.r*(1.-smoothstep(edge-.957,edge,VERTEX.z));
	if(side_street)density*=1.-smoothstep(73.,78.,abs(VERTEX.x));
	density*=1.-smoothstep(24.,46.,distance(CAMERA_POSITION_WORLD,VERTEX));
}

void fragment(){
	ALBEDO=vec3(.081,.063,.049);
	ALPHA=density;
}
