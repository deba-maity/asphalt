shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D painting : source_color, filter_linear_mipmap, repeat_disable;
uniform float crown = 0.0;
varying float leaf_light;
void vertex() {
    vec3 w = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
    float tips = crown > 0.5 ? 1.0-UV.y : 1.0-fract(UV.y*2.0);
    float wind = sin(w.x*1.33+w.z*.82+TIME*.92)+.37*sin(w.z*2.13+TIME*1.66);
    VERTEX.x += tips*tips*wind*mix(.024,.068,crown);
    VERTEX.z += tips*tips*.015*sin(w.x+TIME);
    leaf_light = mix(.78,1.08,tips)*mix(.87,1.0,COLOR.r);
}
void fragment() {
    vec4 leaf=texture(painting,UV);
    ALBEDO=leaf.rgb*leaf_light;
    ALPHA=leaf.a;
    ALPHA_SCISSOR_THRESHOLD=.42;
}
