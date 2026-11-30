shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D mantle : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D cloth_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec4 cloth_color : source_color = vec4(1.0);
uniform int oath = -1;
uniform bool hanging = false;
uniform float wind_time = 0.0;
uniform float heat : hint_range(0.0,1.0) = 0.0;

float drape(vec2 uv, float phase) {
	float pleat = cos(uv.x * 21.0) * (0.032 + 0.025 * uv.y);
	float gust = 0.6 + 0.4 * sin(wind_time * 0.53 + phase);
	float ripple = sin(uv.y * 7.0 - wind_time * 2.3 + phase + uv.x * 3.0);
	float flutter = sin(uv.y * 13.0 - wind_time * 3.3 + uv.x * 7.0);
	return pleat + uv.y * uv.y * (0.12 + gust * (0.135 * ripple + 0.03 * flutter));
}

void vertex() {
	if (hanging) {
		float phase = MODEL_MATRIX[3].x * 0.73 + MODEL_MATRIX[3].z * 0.37;
		VERTEX.z += drape(UV, phase);
		float dz_dx = (drape(UV + vec2(0.005, 0.0), phase) - drape(UV - vec2(0.005, 0.0), phase)) / 0.015;
		float dz_dy = (drape(UV - vec2(0.0, 0.005), phase) - drape(UV + vec2(0.0, 0.005), phase)) / 0.023;
		NORMAL = normalize(vec3(-dz_dx, -dz_dy, 1.0));
	}
}
void fragment() {
	if (hanging) {
		ALBEDO = texture(mantle,UV).rgb;
		ROUGHNESS = .91;
		SPECULAR = .18;
	} else {
		vec3 dyed = texture(mantle, UV).rgb;
		// Bronze embroidery is warmer and lighter than either wool dye.
		float braid = smoothstep(.025,.14,dyed.r-dyed.b) * smoothstep(.015,.19,dyed.g);
		float wear = smoothstep(.55,1.0,UV.y);
		if (oath >= 0 && oath < 3) {
			float value = dot(dyed,vec3(.28,.58,.14));
			vec3 lesson_dye = value * (vec3(.49) + cloth_color.rgb * 4.1);
			dyed = mix(lesson_dye,dyed,braid);
			// Small tide bars let players recognize the sword tutors from behind.
			vec2 p = UV - vec2(.5,.69);
			float bars = 1.0 - smoothstep(.003,.012,abs(fract((p.y+.025)/.050)-.5)*.050);
			bars *= smoothstep(-.02,.0,p.y) * (1.0-smoothstep(.050*float(oath)+.018,.050*float(oath)+.034,p.y));
			bars *= 1.0-smoothstep(.073,.09,abs(p.x));
			dyed = mix(dyed,vec3(.49,.34,.17),bars*.72);
		}
		ALBEDO = dyed * 1.12;
		NORMAL_MAP = texture(cloth_normal,UV*vec2(2.7,3.8)).rgb;
		NORMAL_MAP_DEPTH = mix(.20,.32,wear);
		ROUGHNESS = mix(.94,.62,braid);
		METALLIC = braid*.20;
		EMISSION = vec3(1.0,.29,.06)*heat*braid*.48;
	}
}
