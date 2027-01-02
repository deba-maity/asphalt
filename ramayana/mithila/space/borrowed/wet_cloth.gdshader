shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

// The leading edge is secured to the crossbar. The hanging corners
// respond to the gust a little later than the centre of the cloth.
uniform float breeze;
varying vec2 loom;

void vertex() {
	loom = VERTEX.xz;
	float across = abs(loom.x) / 1.34;
	float back = loom.y / 2.64;
	float free_end = smoothstep(0., .62, back);
	float gust = breeze * 4.9 - loom.y * 2.87 + loom.x * .82;
	VERTEX.y += free_end * (.078 * sin(gust) + .024 * cos(loom.x * 17. - gust * .31));
	VERTEX.y += back * (.18 - .33 * across * across + .043 * sin(loom.x * 9.));
	VERTEX.x += back * back * (.113 * sin(gust * .56) + .018 * cos(14. * loom.y));
}

void fragment() {
	vec2 hem = vec2(1.34 - abs(loom.x), min(loom.y, 2.64 - loom.y));
	float near = min(hem.x, hem.y);
	float along = hem.x < hem.y ? loom.y : loom.x;
	float border = 1. - smoothstep(.114,.127,near);
	float rail = smoothstep(.018,.026,near) - smoothstep(.034,.041,near);
	rail += smoothstep(.091,.097,near) - smoothstep(.105,.112,near);
	vec2 unit = abs(vec2(fract(along * 9.) - .5, (near - .066) * 11.));
	float bead = 1. - smoothstep(.25,.38,unit.x+unit.y);
	float gold = clamp(rail + bead,0.,1.);
	float fold = .5 + .5 * cos(loom.x * 17. + loom.y * .36 - breeze * .81);
	float highlight = pow(fold,4.) * (.5 + .5 * cos(loom.y * 2.9 - breeze));
	vec3 cloth = mix(vec3(.012,.101,.106),vec3(.085,.303,.298),fold);
	cloth += vec3(.23,.183,.147) * highlight;
	vec3 rim = mix(vec3(.02,.08,.097),vec3(.756,.434,.147),gold);
	ALBEDO = mix(cloth,rim,border);
	// Players need to follow three moving silhouettes through the roof.
	ALPHA = mix(.379 + .121 * fold,.822 + .132 * gold,border);
}
