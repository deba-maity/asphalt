shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

uniform sampler2D pigment : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec4 dye : source_color = vec4(1.0);
uniform sampler2D emission_mask : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 emitted : source_color = vec4(0.0,0.0,0.0,1.0);
uniform vec3 key_direction = vec3(0.35,0.82,0.45);
uniform vec3 key_rgb = vec3(0.62,0.56,0.46);
uniform vec3 sky_rgb = vec3(0.48,0.49,0.48);
uniform vec3 fill_direction = vec3(-0.44,0.32,-0.83);
uniform vec3 fill_rgb = vec3(0.0);
uniform vec4 uv_transform = vec4(1.0,1.0,0.0,0.0);
uniform float cutoff = 0.0;
uniform float relief_strength = 0.0;
uniform float metallic = 0.0;
uniform float roughness = 0.8;
uniform bool vertex_pigment = false;
uniform float firelight_amount = 0.0;
varying float firelight;

void vertex() {
    UV = UV * uv_transform.xy + uv_transform.zw;
    firelight = 1.0 + firelight_amount * (sin(TIME*1.7) + 0.44*sin(TIME*4.3));
}

void fragment() {
    vec4 texel = texture(pigment, UV) * dye;
    if (texel.a < cutoff) { discard; }
    vec3 N = normalize(NORMAL);
    if (relief_strength > 0.001) {
        vec2 detail = (texture(relief, UV).rg * 2.0 - 1.0) * relief_strength;
        N = normalize(mat3(TANGENT, BINORMAL, NORMAL) * vec3(detail, sqrt(max(0.05, 1.0 - dot(detail, detail)))));
    }
    vec3 light_dir = mat3(VIEW_MATRIX) * key_direction;
    vec3 fill_dir = mat3(VIEW_MATRIX) * fill_direction;
    float sunlight = max(0.0, dot(N, light_dir));
    float skylight = dot(N, mat3(VIEW_MATRIX) * vec3(0.0,1.0,0.0)) * 0.12 + 0.88;
    vec3 diffuse = sky_rgb * skylight + key_rgb * sunlight * firelight + fill_rgb * max(0.0, dot(N,fill_dir));
    vec3 pigment_rgb = texel.rgb * (vertex_pigment ? COLOR.rgb : vec3(1.0));
    float shine = pow(max(dot(N, normalize(light_dir + VIEW)), 0.0), mix(54.0, 9.0, roughness));
    vec3 reflectance = mix(vec3(0.04), pigment_rgb, metallic);
    ALBEDO = pigment_rgb * diffuse + reflectance * shine * (1.0 - roughness * 0.65) * key_rgb + emitted.rgb * texture(emission_mask, UV).rgb;
}
