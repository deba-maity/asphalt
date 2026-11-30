shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, diffuse_burley, specular_disabled;
uniform sampler2D locks : source_color, filter_linear_mipmap;
varying vec3 crown_normal;
void vertex() {
	// All overlapping curl cards share the scalp's lighting direction.
	vec3 outward = normalize((VERTEX - vec3(0.,.133,0.))*vec3(1.,.91,1.05));
	crown_normal = normalize(MODELVIEW_NORMAL_MATRIX * outward);
}
void fragment() {
	vec4 curl = texture(locks,UV);
	ALBEDO = curl.rgb*1.22;
	NORMAL = normalize(crown_normal);
	ROUGHNESS = .96;
	// The opaque scalp already carries the photographed hair. At frontal
	// angles the cards contribute fine strands, then take over at the outline.
	float silhouette = 1.0-smoothstep(.14,.74,abs(dot(normalize(crown_normal),VIEW)));
	ALPHA = curl.a*mix(.12,1.0,silhouette);
}
