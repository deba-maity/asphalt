shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float strength=.42;

void fragment(){
	vec2 q=(UV-.5)*2.;
	float d=dot(q,q);
	ALBEDO=vec3(.117,.092,.075);
	ALPHA=strength*(1.-smoothstep(.11,1.,d));
}