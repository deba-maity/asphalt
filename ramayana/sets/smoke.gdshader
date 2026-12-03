shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform sampler2D billow : filter_linear_mipmap,repeat_enable;
uniform float clock=0.;
void fragment(){
	vec2 moving=UV*vec2(1.2,1.)-vec2(clock*.011,clock*-.014);
	float a=texture(billow,moving).r;
	float edge=smoothstep(0.,.22,UV.x)*smoothstep(0.,.22,1.-UV.x)*smoothstep(0.,.18,UV.y)*smoothstep(0.,.34,1.-UV.y);
	ALBEDO=mix(vec3(.10,.089,.11),vec3(.24,.161,.145),UV.y);
	ALPHA=a*edge*.40;
}
