shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float density=.46;
void fragment(){
	vec2 p=(UV-.5)*2.;
	float d=dot(p,p);
	ALBEDO=vec3(.065,.047,.031);
	ALPHA=density*pow(max(0.,1.-d),2.);
}
