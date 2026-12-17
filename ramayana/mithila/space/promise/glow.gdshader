shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never;
varying float energy;
void vertex(){
	vec3 at=MODEL_MATRIX[3].xyz;
	float k=at.x*1.5+at.z*4.51;
	energy=.78+.079*sin(TIME*10.+k)+.105*sin(TIME*13.+k*.34);
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	VERTEX.xy*=energy;
}
void fragment(){
	float q=length(UV*2.-1.);
	ALBEDO=vec3(1.0,.52,.18);
	ALPHA=(pow(max(0.,1.-q),3.)*.46+(1.-smoothstep(.0,.17,q))*.48)*energy;
}
