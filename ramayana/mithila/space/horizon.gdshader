shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
uniform sampler2D painting : source_color, filter_linear_mipmap;
uniform vec4 upper_sky : source_color = vec4(.6314,.7961,.7922,1.0);
void fragment() {
	ALBEDO=mix(upper_sky.rgb,texture(painting,UV).rgb,smoothstep(.0,.115,UV.y));
}
