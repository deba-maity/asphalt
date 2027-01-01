shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
varying float density;
uniform float support = -.0028;

void vertex() {
	// The boulder tumbles in flight. Keep its footprint parallel to the
	// field, including when an arm swings it past its first quarter turn.
	vec3 centre = MODEL_MATRIX[3].xyz;
	float scale = length(MODEL_MATRIX[1].xyz);
	float h = max(.0,centre.y-support);
	vec2 slide = vec2(.491,-.753)*min(4.7,h);
	vec3 p = vec3(centre.x,support,centre.z);
	float radius = support>1. ? .722*scale : scale+.181*h;
	p.xz += VERTEX.xz*radius+slide;
	POSITION = PROJECTION_MATRIX*(VIEW_MATRIX*vec4(p,1.));
	float lift = support>1. ? smoothstep(.61,1.19,h) : smoothstep(.09,6.83,h);
	density = COLOR.r*(1.-lift)*(1.-smoothstep(23.,44.,distance(p,CAMERA_POSITION_WORLD)));
}

void fragment() {
	ALBEDO = vec3(.067,.041,.054);
	ALPHA = density;
}
