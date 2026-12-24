shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform sampler2D roughness_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D soil : source_color, repeat_enable, filter_linear_mipmap;
uniform float scorched = 0.0;
varying vec3 point;

void vertex() {
	point = VERTEX;
}

void fragment() {
	vec2 p = point.xz;
	float grit = texture(roughness_map,p*0.185).r;
	float dust = texture(roughness_map,p*0.034).g;
	vec3 earth_grain = texture(soil,p*vec2(0.217,0.239)).rgb;
	float broken = earth_grain.r;
	float patches = texture(soil,p*vec2(0.051,0.049)).g;
	float edge = abs(p.x + sin(p.y*0.12) * 0.46 + (dust - 0.5) * 1.95);
	float path = 1.0 - smoothstep(5.4,10.5,edge);
	float wheel = min(abs(edge - 1.41),abs(edge - 4.75));
	float rut = 1.0 - smoothstep(0.015,0.135+grit*0.04,wheel);
	vec3 earth = mix(vec3(0.252,0.253,0.109),vec3(0.311,0.205,0.130),scorched);
	earth = mix(earth,vec3(0.533,0.389,0.233),path);
	float canopy = smoothstep(5.0,13.0,edge) * smoothstep(0.122,0.826,patches);
	earth *= 0.419 + 0.248*dust + 0.216*grit + broken*0.718 + patches*0.416 - rut*0.157;
	earth *= 1.0-canopy*0.562;
	earth = mix(earth,earth_grain*(0.893+0.219*path),0.163);
	float haze = smoothstep(41.0,96.0,length((INV_VIEW_MATRIX[3].xyz - (MODEL_MATRIX*vec4(point,1.0)).xyz).xz));
	ALBEDO = mix(earth,vec3(0.464,0.482,0.363),haze*0.7);
}
