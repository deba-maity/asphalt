shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 tip_shift;
void vertex() {
	VERTEX += tip_shift * UV2.x * UV2.x;
}
void fragment() {
	ALBEDO = COLOR.rgb * (FRONT_FACING ? 1.0 : .82);
}
