shader_type canvas_item;
render_mode unshaded;
uniform float distant_shift = 0.0;
uniform float river_time;
uniform float ripple_detail;

void fragment() {
	// The walking plane stays in world space. Only the valley beyond it drifts.
	float far_layer=1.0-smoothstep(0.47,0.76,UV.y);
	float x=clamp(UV.x-distant_shift*far_layer,0.001,0.999);
	vec2 uv=vec2(x,UV.y);
	vec4 paint=texture(TEXTURE,uv);
	if (ripple_detail>0.0 && uv.y>.53 && uv.y<.755 && uv.x>.13 && uv.x<.83) {
		float band=smoothstep(.53,.59,uv.y)*(1.0-smoothstep(.717,.755,uv.y));
		float water=band*smoothstep(.025,.17,paint.g-paint.r)*ripple_detail;
		float ripple=sin(uv.y*725.0+river_time*1.8+sin(uv.x*26.0-river_time*.42));
		uv.x+=water*ripple*.00073;
		paint=texture(TEXTURE,uv);
		paint.rgb+=vec3(.012,.010,.005)*water*ripple;
	}
	COLOR=paint*COLOR.a;
}
