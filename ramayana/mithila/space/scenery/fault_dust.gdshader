shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

// Folded pieces of the ground roll around the impact point. Follow
// radius, so a pause holds the curl and the dissipating tail together.
uniform sampler2D earth : source_color, filter_linear_mipmap, repeat_enable;
uniform float dusk = 0.;
varying vec2 grain;
varying float span;
varying float opacity;

void vertex() {
	span = smoothstep(1.92,14.95,length(MODEL_MATRIX[0].xyz));
	grain = VERTEX.xz*5.219+UV*vec2(.741,-1.376*span);
	opacity = (1.-smoothstep(.473,.997,span))*(.634+.071*VERTEX.z);
	// Anchor the foot of the plume to the ground for the full pulse.
	VERTEX.y -= MODEL_MATRIX[3].y*(1.-smoothstep(.0,.037,VERTEX.y))/max(.11,length(MODEL_MATRIX[1].xyz));
}

void fragment() {
	vec2 detail = texture(earth,grain).gr;
	float s = sin(clamp(UV.x,.0,1.)*3.14159);
	float t = sin(clamp(UV.y,.0,1.)*3.14159);
	float grit = texture(earth,grain*1.947+span).r;
	float fade = smoothstep(.042,.927,s*t*(.279+detail.y+.64*grit));
	vec3 ochre = mix(vec3(.393,.254,.147),vec3(1.,.879,.628),.381*detail.r+.541*UV.y);
	vec3 ash = mix(vec3(.186,.137,.131),vec3(.715,.426,.185),.817*UV.y);
	ALBEDO = mix(ochre,ash,dusk)*(.827+.517*detail.r);
	ALPHA = fade*opacity*(1.-smoothstep(.09,.86,span)*(.54-.33*detail.g));
}
