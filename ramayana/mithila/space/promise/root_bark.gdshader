shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// UV follows the growth of the branch. The same bark runs from the
// crown down to the fine roots even where the grain turns sideways.
uniform sampler2D skin : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 archer = vec3(0.0);
varying vec3 world;
varying vec3 lit;
varying vec2 shade;
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world = p;
	vec3 n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	vec3 eye = normalize(CAMERA_POSITION_WORLD - p);
	if (dot(n,eye)<0.0) n = -n;
	float top = smoothstep(-.58,.94,dot(n,normalize(vec3(-.46,.76,.39))));
	float reflected = smoothstep(-.86,.36,n.y);
	float foot = mix(.43,1.,smoothstep(-.04,.56,p.y));
	float canopy = .86 + .14*sin(4.75*p.x + 3.24*p.y + 1.57*sin(5.6*p.z-1.21*p.y));
	lit = COLOR.rgb * foot * canopy * mix(vec3(.35,.39,.47),vec3(1.47,1.4,1.22),top);
	shade = vec2(reflected, pow(1.0-clamp(dot(n,eye),.0,1.),3.)*top);
}
void fragment() {
	vec3 sight = archer - CAMERA_POSITION_WORLD;
	vec3 delta = world - CAMERA_POSITION_WORLD;
	float depth = dot(delta, sight) / max(dot(sight,sight), .001);
	// The two-sided bark can surround the near plane when backing up.
	if (depth < .96 && length(delta - sight * depth) < mix(1.35,.61,clamp(depth,0.,1.))) discard;
	vec3 bark = texture(skin,UV).rgb;
	vec3 grain = vec3(.32)+bark*vec3(2.75,3.7,4.5);
	float detail = texture(skin,UV*vec2(2.07,1.14)+vec2(.15,.35)).g;
	bool natural = UV.x>=-.05 && COLOR.r>COLOR.g;
	ALBEDO = lit * (natural ? grain*(.89+.69*detail) : vec3(1.)) + vec3(.043,.046,.032)*shade.y;
	if(natural){
		float lichen = smoothstep(.72,.95,shade.x)*smoothstep(.104,.33,detail);
		ALBEDO = mix(ALBEDO,vec3(.142,.175,.067)*(.44+detail),lichen*.68);
	}
}
