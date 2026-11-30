shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D brocade : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D saddle : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D etched_iron : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tool_marks : filter_linear_mipmap, repeat_enable;
uniform sampler2D steel_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D linen_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D leather_normal : hint_normal, filter_linear_mipmap, repeat_enable;

uniform bool circlet = false;
uniform vec4 metal_color : source_color = vec4(.38,.27,.14,1.0);
uniform float heat : hint_range(0.0,1.0) = 0.0;

void fragment() {
	float kind = COLOR.r;
	float wear = COLOR.g;
	float grain = texture(tool_marks,UV*1.6).r;
	vec3 pigment;
	if (circlet) {
		float polished = smoothstep(.44,.84,COLOR.r);
		vec3 iron = vec3(.073,.084,.083)*(.79+.34*grain);
		vec3 brass = metal_color.rgb*(.72+.37*grain);
		pigment = mix(iron,brass,.13+.71*polished);
		METALLIC = .78;
		ROUGHNESS = .63-.23*polished+.12*(grain-.48);
		EMISSION = vec3(1.0,.25,.043)*heat*polished;
	} else if (kind < .19) {
		// Sample the plain warp beside the embroidered crest. A tilted
		// repeat follows the cut of the scarf and its quilted sleeves.
		vec2 weave = vec2(.735+.105*fract(UV.x+.19*UV.y),.27+.25*fract(UV.y));
		vec3 wool = texture(brocade,weave).rgb;
		float fiber = dot(wool,vec3(.38,.48,.14));
		pigment = mix(wool*1.21,vec3(.92,.85,.80)*fiber,.42) * (.92+.40*wear);
		if (kind>.10) {
			// Salt-bleached flax on the first teacher's asymmetric wrap.
			pigment = mix(vec3(.24,.238,.202),vec3(.39,.38,.315),clamp(fiber*2.2,0.,1.))*(.86+.21*wear);
		}
		NORMAL_MAP = texture(linen_normal,UV*1.8).rgb;
		NORMAL_MAP_DEPTH = .30;
		ROUGHNESS = .96;
		SPECULAR = .18;
	} else if (kind < .50) {
		pigment = texture(saddle,UV*.64).rgb * vec3(.76,.79,.77) * mix(.76,1.13,wear);
		NORMAL_MAP = texture(leather_normal,UV*2.0).rgb;
		NORMAL_MAP_DEPTH = .32;
		ROUGHNESS = .79-.12*wear;
	} else {
		float rim = smoothstep(.42,.84,wear);
		vec3 patina = texture(etched_iron,UV).rgb;
		pigment = kind < .83 ? patina * mix(.88,1.54,rim) :
			mix(vec3(.235,.132,.055),vec3(.53,.365,.180),.22+.62*rim) * (.82+.39*grain);

		NORMAL_MAP = texture(steel_normal,UV*1.35).rgb;
		NORMAL_MAP_DEPTH = .23;
		METALLIC = kind < .83 ? .61 : .76;
		ROUGHNESS = .62 - .21*rim + (grain-.50)*.12;
		if (kind>.735 && kind<.83) {
			// The center channel retains oxide. The narrow bevel burnishes
			// brighter as the sword turns, with fine longitudinal grinding.
			vec2 scratch_uv = UV*vec2(2.6,1.8);
			float grind = texture(tool_marks,scratch_uv*vec2(3.1,.28)).r;
			float face = smoothstep(.32,.86,wear);
			pigment = mix(vec3(.155,.182,.197),vec3(.51,.55,.56),face);
			pigment *= .72+.20*grind+.20*texture(etched_iron,scratch_uv).g;
			METALLIC = .81;
			ROUGHNESS = mix(.49,.26,face)+.075*(grind-.5);
			NORMAL_MAP = texture(steel_normal,scratch_uv).rgb;
			NORMAL_MAP_DEPTH = .095;
			// Two armories stamped the flats beside the fuller: a rising sun
			// on the Warden's blade and a small lozenge on the traveler's.
			vec2 p = (UV-vec2(.67,.069))*vec2(1.,8.);
			float mark = COLOR.b<.5 ? abs(length(p)-.047) : abs(abs(p.x)+abs(p.y)-.048);
			float stroke = 1.-smoothstep(.006,.009+fwidth(mark),mark);
			pigment *= 1.-.49*stroke;
			ROUGHNESS += .11*stroke;
		}
	}
	ALBEDO = pigment * (.83+.29*grain) * (.89+.19*COLOR.b);
}
