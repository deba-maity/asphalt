shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

void fragment() {
	vec2 p=(UV-.5)*2.;
	ALBEDO=vec3(.062,.039,.028);
	ALPHA=.51*exp(-4.1*dot(p,p))*(1.-smoothstep(.64,1.,dot(p,p)));
}
