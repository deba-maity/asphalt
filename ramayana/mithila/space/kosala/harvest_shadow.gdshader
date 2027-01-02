shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
void fragment(){
	vec2 p=(UV-.5)*vec2(2.,1.27);
	float d=min(length(p-vec2(.0,.1)),length(vec2(abs(p.x)-.479,p.y+.133)));
	ALBEDO=vec3(.086,.039,.023);
	ALPHA=.64*(1.-smoothstep(.13,.379,d));
}
