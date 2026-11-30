shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D stone_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_normals : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform int surface_kind = 0;
varying vec3 shore_pos;
varying vec3 local_stone;

void vertex() {
	local_stone = VERTEX;
	shore_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (surface_kind == 1) {
		// Each physical flagstone keeps its broad face; the grit is smaller than a joint.
		float fleck = texture(stone_color,shore_pos.xz * .84).g;
		float wash = texture(stone_color,shore_pos.xz * .16 + vec2(.33,.41)).r;
		vec3 slate = mix(vec3(.096,.110,.115),vec3(.218,.223,.207),smoothstep(.047,.44,fleck));
		ALBEDO = slate * mix(.82,1.10,smoothstep(.03,.37,wash));
		ROUGHNESS = mix(.73,.91,smoothstep(.04,.46,fleck));
		SPECULAR = .26;
	} else if (surface_kind == 2) {
		float mineral = texture(stone_color, UV * vec2(.65,.48)).g;
		float bedding = local_stone.y * 6.8 + local_stone.x * .22 + local_stone.z * .27 + mineral * 1.8;
		float seam = 1.0 - smoothstep(.08, .30 + min(fwidth(bedding), .35), abs(sin(bedding)));
		float wet = 1.0 - smoothstep(-1.57, -.63, local_stone.y + mineral * .24);
		float lichen = smoothstep(-.12, .42, local_stone.y) * smoothstep(.09,.31,mineral);
		vec3 slate = mix(vec3(.090,.104,.111), vec3(.25,.218,.176), smoothstep(.035,.43,mineral));
		slate *= 1.0 - .28 * seam;
		ALBEDO = mix(slate, vec3(.235,.24,.149), lichen * .49) * (1.0 - wet * .45);
		ROUGHNESS = mix(.91,.41,wet);
		SPECULAR = mix(.22,.43,wet);
	} else {
		vec2 p = shore_pos.xz;
		vec2 uv = p * .50;
		vec3 stone = texture(stone_color, uv).rgb;
		vec3 surface = texture(stone_arm, uv).rgb;
		// Saltwater gathers in low stones towards the sea. The broken boundary
		// follows the mortar so it reads as damp paving, even with shadows off.
		float tide = length(p * vec2(.94, 1.06)) + .94 * sin(.56 * p.y + .27 * p.x)
		+ .58 * sin(.91 * p.x - .43 * p.y) + .24 * sin(1.73 * p.y);
		float exposure = smoothstep(5.5, 10.8, tide);
		float damp = exposure * smoothstep(.07, .72, exposure + .38 * (1.0 - surface.r));
		vec3 dry_tint = mix(vec3(.38, .43, .46), vec3(.43, .42, .38), 1.0 - smoothstep(1.8, 6.5, length(p)));
		ALBEDO = stone * mix(dry_tint, vec3(.16, .216, .255), damp);
		ROUGHNESS = mix(clamp(.40 + .60 * surface.g, .40, 1.0), .26 + .29 * surface.g, damp);
		SPECULAR = mix(.35, .68, damp);
		AO = surface.r;
		NORMAL_MAP = texture(stone_normals, uv).rgb;
		NORMAL_MAP_DEPTH = mix(.84, .60, damp);
	}
}
