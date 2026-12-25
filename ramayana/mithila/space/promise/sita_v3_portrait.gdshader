shader_type spatial;
render_mode unshaded, cull_back;
#include "res://mithila/space/promise/dermis.gdshaderinc"
#include "res://mithila/space/promise/reflection.gdshaderinc"

uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D mask_tex : filter_linear_mipmap, repeat_disable;
uniform sampler2D eye_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

uniform vec3 corneal_centre = vec3(0.0362, 0.04426, 0.10711);
uniform float eye_radius_scale = 1.0;
uniform float close_lid = 0.0;
uniform bool show_nath = true;
uniform bool bridal_bindi = true;
uniform vec2 bindi_uv = vec2(0.50, 0.625);
uniform float bindi_radius = 0.0085;
uniform vec3 bindi_colour = vec3(0.46, 0.042, 0.058);

varying vec3 head_local;
varying vec3 point;
varying vec3 view_direction;
varying vec3 macro_normal;
varying vec3 tangent_axis;
varying vec3 bi_axis;
varying vec4 vtag;

// WebGL2 / Android compact sparse morph stream (exact contract with bake_shapes.gd).
uniform bool has_expressions = false;
uniform highp sampler2D expression_rows : filter_nearest, repeat_disable;
uniform float speech_weights[28];
uniform highp float expression_factor = 1.0;

void vertex() {
	vtag = COLOR;
	if (!show_nath && COLOR.r > 0.875) {
		VERTEX = vec3(0.0);
	} else if (COLOR.r < 0.125 && VERTEX.y < -0.114) {
		// Tuck the rigid lower neck/chest skirt cleanly inside the skinned neck cylinder
		// (NO fragment discard — avoids AMD OpenGL Compatibility stippling & Z-artifacts!)
		VERTEX = vec3(VERTEX.x * 0.12, max(VERTEX.y, -0.122), VERTEX.z * 0.12);
	} else if (has_expressions) {
		int first = int(UV2.x);
		int count = int(UV2.y);
		float parity = sign(dot(cross(NORMAL, TANGENT), BINORMAL));
		vec3 rest_tangent = TANGENT;
		for (int j = 0; j < count; j++) {
			int coord = first + j;
			ivec2 at = ivec2((coord & 255) * 3, coord >> 8);
			vec4 delta = texelFetch(expression_rows, at, 0);
			highp float blend = speech_weights[clamp(int(delta.w), 0, 27)] * expression_factor;
			vec4 axis = texelFetch(expression_rows, at + ivec2(1, 0), 0);
			VERTEX += blend * delta.xyz;
			vec4 bend = texelFetch(expression_rows, at + ivec2(2, 0), 0);
			NORMAL += blend * bend.xyz;
			TANGENT += blend * (axis.xyz + rest_tangent * bend.w);
			parity += blend * axis.w;
		}
		NORMAL = normalize(NORMAL);
		TANGENT = normalize(TANGENT);
		BINORMAL = cross(NORMAL, TANGENT) * sign(parity);
	}
	head_local = VERTEX;
	point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	view_direction = CAMERA_POSITION_WORLD - point;
	macro_normal = MODEL_NORMAL_MATRIX * NORMAL;
	illumination = actor_light(point, normalize(macro_normal), 1.0 - smoothstep(-0.145, -0.095, VERTEX.y));
	tangent_axis = MODEL_NORMAL_MATRIX * TANGENT;
	bi_axis = MODEL_NORMAL_MATRIX * BINORMAL;
}

vec3 shade_eye(vec2 uv, vec3 n, vec3 v, float time, vec3 cam_r, vec3 cam_u) {
	vec3 tex = texture(eye_tex, uv).rgb;
	// Subtle living eye lighting from real world key / wedding firelight
	vec3 key_dir = DAY_KEY;
	vec3 key_col = vec3(1.18, 1.12, 1.04);
	if (sunset > 0.001) {
		vec3 to_fire = wick_at(point, time);
		float d2 = dot(to_fire, to_fire);
		vec3 fire_dir = to_fire * inversesqrt(max(0.001, d2));
		key_dir = normalize(mix(DAY_KEY, fire_dir, sunset));
		vec3 fire_col = vec3(1.18, 0.78, 0.48) * flutter(time) / (0.85 + d2 * 0.45);
		key_col = mix(key_col, vec3(0.45, 0.46, 0.56) + fire_col, sunset);
	}
	// Soft warm realistic Indian sclera illumination (never neon glowing white in firelight!)
	float nl = sat(dot(n, key_dir) * 0.55 + 0.45);
	vec3 ambient = mix(vec3(0.42, 0.41, 0.44), vec3(0.28, 0.25, 0.29), sunset);
	vec3 col = tex * (ambient + key_col * 0.58 * nl);

	// Deeper upper-lid ambient shadow across top of cornea + tear-duct warmth
	float lid_h = head_local.y - corneal_centre.y;
	float upper_ao = smoothstep(0.0098, 0.0004, lid_h);
	col *= mix(0.32, 1.0, upper_ao);
	float inner_d = 1.0 - smoothstep(0.015, 0.025, abs(head_local.x));
	col = mix(col, col * vec3(1.06, 0.80, 0.76), inner_d * 0.34);
	// Warm amber lower-iris internal scatter bounce (brings dark Indian eyes vividly to life!)
	float iris_glow = smoothstep(0.002, -0.0055, lid_h) * smoothstep(0.009, 0.002, abs(abs(head_local.x) - corneal_centre.x));
	col += vec3(0.11, 0.048, 0.016) * iris_glow * mix(0.65, 1.0, sunset);

	// Crisp living wet-cornea dual catchlight anchored toward upper-left 10 o'clock (never dead-center pinhole!)
	vec3 glint_dir = normalize(mix(key_dir, normalize(v - cam_r * 0.46 + cam_u * 0.56), 0.72));
	vec3 h_key = normalize(v + glint_dir);
	vec3 h_sky = normalize(v + normalize(v + cam_r * 0.38 + cam_u * 0.62));
	float glint_sharp = pow(sat(dot(n, h_key)), 165.0) * 1.12;
	float glint_soft = pow(sat(dot(n, h_sky)), 55.0) * 0.34;
	vec3 glint_col = mix(vec3(1.0, 0.96, 0.91), vec3(1.0, 0.88, 0.70), sunset);
	// Wet meniscus sheen right along lower lid rim
	float wet_rim = exp(-pow((lid_h + 0.0046) * 420.0, 2.0)) * 0.14 * (1.0 - close_lid);
	col += glint_col * glint_sharp + vec3(0.76, 0.83, 0.96) * (glint_soft + wet_rim);
	return clamp(col, vec3(0.0), vec3(1.0));
}

vec3 shade_gold(vec3 n, vec3 v, float time, bool pearl) {
	vec3 key_dir = DAY_KEY;
	vec3 key_col = vec3(1.2, 1.1, 0.95);
	if (sunset > 0.001) {
		vec3 tf = wick_at(point, time);
		float d2 = dot(tf, tf);
		key_dir = normalize(mix(DAY_KEY, tf * inversesqrt(max(0.001, d2)), sunset));
		key_col = mix(key_col, vec3(1.35, 0.84, 0.42) * flutter(time), sunset);
	}
	vec3 h = normalize(v + key_dir);
	float ndl = sat(dot(n, key_dir));
	float fres = pow(1.0 - sat(dot(n, v)), 3.0);
	if (pearl) {
		vec3 base = vec3(0.92, 0.88, 0.82) * (0.48 + 0.56 * ndl);
		float sp = pow(sat(dot(n, h)), 64.0) * 0.65;
		return base + key_col * (sp + 0.18 * fres);
	}
	vec3 gold = vec3(0.82, 0.56, 0.17) * (0.42 + 0.68 * ndl);
	float sp = pow(sat(dot(n, h)), 88.0) * 1.15;
	return gold + vec3(1.0, 0.84, 0.46) * key_col * (sp + 0.25 * fres);
}

void fragment() {
	vec3 n = normalize(macro_normal);
	vec3 v = normalize(view_direction);
	float mid = vtag.r;
	if (mid < 0.125) {
		// Skin / Face / Neck / Ears / Brows / Lips — warm golden-wheatish Indian radiance!
		vec3 raw_p = texture(pigment, UV).rgb;
		float p_lum = dot(raw_p, vec3(0.299, 0.587, 0.114));
		// Detect painted scalp hair above forehead/temples (UV.y < 0.285) so dermis() doesn't turn it blue-slate!
		float scalp_m = smoothstep(0.18, 0.10, p_lum) * smoothstep(0.292, 0.258, UV.y);
		vec3 base = raw_p * vec3(1.06, 0.94, 0.83);
		vec4 m = texture(mask_tex, UV);
		float rough = m.r;
		float sss = m.g;
		float is_lip = m.b;
		float ao = m.a;
		float oil = clamp(1.0 - rough, 0.08, 0.72) * 0.74;
		// Subtle micro-pore tangent normal (breaks up flat forehead & cheek sheen)
		vec3 tn = texture(relief, UV).rgb * 2.0 - 1.0;
		vec3 tx = normalize(tangent_axis);
		vec3 ty = normalize(bi_axis);
		vec3 bump = normalize(n + (tx * tn.x + ty * tn.y) * 0.38 * (1.0 - 0.55 * is_lip));
		// Dynamic crisp traditional velvet kumkum bindi (with delicate center satin sheen!)
		float bindi_m = 0.0;
		if (bridal_bindi) {
			vec2 bd_v = UV - bindi_uv;
			float bd = length(bd_v);
			float b_aa = max(0.0006, fwidth(bd));
			bindi_m = 1.0 - smoothstep(bindi_radius - b_aa, bindi_radius + b_aa, bd);
			float b_core = 1.0 - smoothstep(0.0, bindi_radius * 0.72, length(bd_v - vec2(-0.0007, -0.0009)));
			vec3 b_col = bindi_colour * (0.90 + 0.24 * b_core);
			base = mix(base, b_col, bindi_m);
			oil = mix(oil, 0.38, bindi_m);
		}
		// Rich warm natural rosewood lip tint (alive in both daylight & firelight!)
		base = mix(base, base * vec3(1.10, 0.74, 0.73) + vec3(0.075, 0.015, 0.022), is_lip * 0.62);
		// Shared world-space wrapped-SSS dermis shader (matches body skin seamlessly!)
		vec3 col = dermis(base, n, n, bump, v, point, mix(0.65, 1.0, ao), oil, sss * 0.85, TIME, INV_VIEW_MATRIX[0].xyz);
		// Blend rich warm espresso-brown hair shading onto scalp hairline so it matches 3D Hair seamlessly!
		if (scalp_m > 0.01) {
			vec3 hk = sunset > 0.001 ? normalize(wick_at(point, TIME)) : DAY_KEY;
			float h_nl = sat(dot(n, hk) * 0.6 + 0.4);
			float h_an = pow(sat(dot(n, normalize(v + hk))), 18.0);
			vec3 h_col = raw_p * mix(vec3(0.75, 0.66, 0.58), vec3(0.95, 0.70, 0.48), sunset) * (0.55 + 0.70 * h_nl);
			h_col += mix(vec3(0.28, 0.21, 0.16), vec3(0.36, 0.22, 0.12), sunset) * h_an * 0.35;
			col = mix(col, h_col, scalp_m);
		}
		// Soft luminous satin sheen on lips
		if (is_lip > 0.02) {
			vec3 ldir = sunset > 0.001 ? normalize(wick_at(point, TIME)) : DAY_KEY;
			float lip_gl = pow(sat(dot(bump, normalize(v + ldir))), 26.0) * 0.16 * is_lip;
			col += mix(vec3(1.0, 0.94, 0.90), vec3(1.0, 0.78, 0.55), sunset) * lip_gl;
		}
		ALBEDO = col;
	} else if (mid < 0.375) {
		ALBEDO = shade_eye(UV, n, v, TIME, normalize(INV_VIEW_MATRIX[0].xyz), normalize(INV_VIEW_MATRIX[1].xyz));
	} else if (mid < 0.625) {
		// Feathered espresso-black silk eyelashes
		float tip = sat(vtag.g);
		vec3 lcol = mix(vec3(0.024, 0.015, 0.013), vec3(0.068, 0.044, 0.036), tip * 0.65);
		ALBEDO = lcol * mix(1.0, 0.78, sunset);
	} else if (mid < 0.875) {
		// Oral cavity & natural shaded ivory teeth
		bool teeth = vtag.g > 0.5;
		if (teeth) {
			vec3 tcol = vec3(0.76, 0.72, 0.67);
			float lit_m = mix(0.62, 0.48, sunset);
			ALBEDO = tcol * lit_m * mix(vec3(1.0), vec3(1.05, 0.88, 0.72), sunset);
		} else {
			ALBEDO = vec3(0.11, 0.034, 0.032);
		}
	} else {
		// Bridal Nath (gold hoop + pearls, hidden in Courtyard via vertex collapse!)
		ALBEDO = shade_gold(n, v, TIME, vtag.g > 0.5);
	}
}
