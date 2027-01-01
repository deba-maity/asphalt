shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// Position and tint are the original moving crop's MultiMesh channels.
// The shaded windward face must still reveal an animal pushing through.
uniform float dusk = .0;
uniform vec4 baskets;
varying vec3 diffuse;
varying flat int kind;

void vertex() {
	// Keep short stubble around each shelf. Both gates and the clue
	// between them remain visible at the full animated height.
	vec2 root = MODEL_MATRIX[3].xz;
	float edge = min(distance(root,baskets.xy),distance(root,baskets.zw));
	VERTEX *= mix(.061,1.,smoothstep(.626,1.29,edge));
	vec3 n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	float key = dot(n,vec3(-.392,.721,.572));
	float ground = .43+.57*smoothstep(.07,1.36,VERTEX.y);
	float light = .77+.31*abs(key)+.12*key;
	kind = int(COLOR.a > .30);
	diffuse = COLOR.rgb*ground*light*mix(vec3(1.061,1.018,.983),vec3(.696,.581,.56),dusk);
}

void fragment() {
	float exposure = 1.;
	if (kind==1) {
		vec2 p = UV*vec2(9.,11.);
		vec2 footprint = fwidth(p);
		p.x += .5*floor(p.y);
		vec2 seed = fract(p)-.5;
		float scale = 1.-smoothstep(.27,1.2,max(footprint.x,footprint.y));
		exposure += (.074-.24*smoothstep(.1,.52,length(seed)))*scale;
	}
	vec3 tone = diffuse*exposure;
	ALBEDO = OUTPUT_IS_SRGB?tone:pow(max(tone,vec3(.0)),vec3(2.2));
}
