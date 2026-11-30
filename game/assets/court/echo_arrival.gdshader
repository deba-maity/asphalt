shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float height = -0.15;
uniform float ground_y = 0.0;
uniform vec4 ash : source_color = vec4(.4,.65,.6,1.0);
uniform vec4 tint : source_color = vec4(.55,.59,.60,1.0);
uniform sampler2D color_map : source_color, hint_default_white, filter_linear_mipmap;

varying vec3 place;
varying float sky;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 outward = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	sky = .43+.42*max(0.,dot(outward,normalize(vec3(-.45,.80,.34))))+.15*max(0.,outward.y);
}

void fragment() {
	float grain = sin(place.x*32.1+place.z*23.6)*sin(place.y*25.7-place.x*7.0);
	float boundary = height-(place.y-ground_y)+grain*.046;
	if (boundary < 0.0) discard;
	float edge = 1.-smoothstep(.008,.18,boundary);
	float cooling = 1.-smoothstep(.1,.55,boundary);
	float rim = pow(1.-clamp(abs(dot(normalize(NORMAL),VIEW)),0.,1.),2.);
	vec3 base = texture(color_map,UV).rgb*tint.rgb*sky;
	ALBEDO = mix(base,ash.rgb*(.88+.50*sky),edge)+ash.rgb*(.18*cooling+.16*rim);
}
