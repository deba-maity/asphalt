shader_type spatial;
render_mode unshaded;
uniform sampler2D cloth_and_stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D ground_light : filter_linear_mipmap, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D silhouette_map : filter_linear, repeat_disable, hint_default_black;
uniform bool use_silhouette = false;
uniform mat4 light_view;
uniform float shadow_width = 10.0;
varying vec2 courtyard_map;
varying vec2 shadow_uv;
void vertex() {
    vec4 world = MODEL_MATRIX * vec4(VERTEX, 1.0);
    courtyard_map = world.xz / 48.0 + vec2(0.5);
    vec3 projected = (light_view * world).xyz;
    shadow_uv = vec2(projected.x,-projected.y) / shadow_width + vec2(0.5);
}
void fragment() {
    vec2 shadow = texture(ground_light, courtyard_map).rg;
    vec3 daylight = mix(vec3(1.0), vec3(0.52, 0.62, 0.74), shadow.r);
    vec3 reflected_light = mix(vec3(1.0), vec3(0.76, 0.77, 0.79), shadow.g);
    ALBEDO = texture(cloth_and_stone, UV).rgb * tint.rgb * COLOR.rgb * daylight * reflected_light;
    if (use_silhouette && all(greaterThan(shadow_uv,vec2(0.005))) && all(lessThan(shadow_uv,vec2(0.995)))) {
        vec2 texel=1.0/vec2(textureSize(silhouette_map,0));
        float people=texture(silhouette_map,shadow_uv).r*0.40;
        people+=texture(silhouette_map,shadow_uv+texel*vec2(1.1,.35)).r*.15;
        people+=texture(silhouette_map,shadow_uv+texel*vec2(-1.1,-.35)).r*.15;
        people+=texture(silhouette_map,shadow_uv+texel*vec2(.35,-1.1)).r*.15;
        people+=texture(silhouette_map,shadow_uv+texel*vec2(-.35,1.1)).r*.15;
        ALBEDO*=mix(vec3(1.0),vec3(.55,.61,.69),people);
    }
}
