shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D silk : source_color, filter_linear_mipmap, repeat_disable;
varying float fold;
void vertex() {
    float t=UV.x;
    vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    float phase=world.x*.74+world.z*.38-TIME*2.1+t*5.8;
    VERTEX.z+=t*t*(.12*sin(phase)+.035*sin(phase*2.15));
    VERTEX.y+=t*t*.047*cos(phase*1.2);
    fold=.89+.14*cos(phase)*t;
}
void fragment() {
    ALBEDO=texture(silk,UV).rgb*fold;
}
