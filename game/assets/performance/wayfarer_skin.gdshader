shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D portrait : source_color, filter_linear_mipmap;
uniform sampler2D skin_normal : hint_normal, filter_linear_mipmap;
uniform sampler2D surface_map : filter_linear_mipmap;

void fragment() {
	vec3 region = texture(surface_map,UV).rgb;
	float hair = region.r;
	float wet = region.b;
	vec3 skin = texture(portrait,UV).rgb;
	ALBEDO = skin * mix(1.0,1.22,hair) * mix(vec3(1.0),vec3(.79,.78,.73),wet);
	ROUGHNESS = mix(mix(.76,.53,region.g),.98,hair) - .29*wet;
	SPECULAR = mix(.29,.022,hair) + .17*wet;
	NORMAL_MAP = texture(skin_normal,UV).rgb;
	NORMAL_MAP_DEPTH = mix(.46,.68,hair);
}
