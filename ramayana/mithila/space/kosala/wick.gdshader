shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, blend_add, shadows_disabled;

uniform float strength=.76;
varying float flutter;
void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	flutter=1.+.08*sin(TIME*8.51+p.x)+.066*sin(2.795*TIME-p.z);
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	vec2 d=2.*(UV-.5);
	float r=dot(d,d);
	ALBEDO=vec3(1.,.432,.116);
	ALPHA=flutter*strength*(.14*exp(-3.8*r)+.215*exp(-19.*r))*(1.-smoothstep(.64,1.,r));
}