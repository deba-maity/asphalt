shader_type spatial;
render_mode unshaded, shadows_disabled, blend_add, depth_draw_never;

varying float warmth;
varying float height;
void vertex(){
	height=clamp((VERTEX.y-.196)/.143,.0,1.);
	float offset=2.7*VERTEX.x+5.47*VERTEX.z;
	float flare=.58*sin(7.33*TIME+offset)+.42*sin(17.2*TIME-offset);
	VERTEX.y+=.023*height*flare;
	VERTEX.x+=.018*height*height*(flare+.197);
	warmth=.861+.137*flare;
}

void fragment(){
	vec3 tone=mix(vec3(1.,.92,.592),vec3(1.,.36,.0),smoothstep(.13,.81,height));
	ALBEDO=OUTPUT_IS_SRGB?tone:pow(tone,vec3(2.2));
	ALPHA=warmth*(1.-.62*smoothstep(.32,1.,height));
}
