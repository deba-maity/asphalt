shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
varying vec3 illumination;
varying vec2 tile_origin;

// The static city uses one material across stone, copper, fired clay, paint and windows.
// Every visible actor keeps its own full-rate skeletal and surface detail.
void vertex() {
    float tile = floor(UV2.x);
    tile_origin = vec2(mod(tile, 4.0), floor(tile / 4.0)) * 0.25;
    vec3 n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
    float sun = max(0.0, dot(n, vec3(-0.684, 0.423, -0.595)));
    float flutter = 1.0 + 0.052 * (sin(TIME * 1.7) + 0.44 * sin(TIME * 4.3));
    illumination = COLOR.rgb * (vec3(0.48, 0.46, 0.50) * (0.88 + 0.12 * n.y)
            + vec3(0.70, 0.45, 0.31) * sun * flutter);
    if (tile == 7.0) { illumination += vec3(0.266, 0.145, 0.079); }
    if (tile == 8.0) { illumination += vec3(0.090, 0.053, 0.027); }
}

void fragment() {
    const float swatch = 368.0 / 1536.0;
    vec2 p = tile_origin + vec2(8.0 / 1536.0) + fract(UV) * swatch;
    ALBEDO = textureGrad(sheet, p, dFdx(UV) * swatch, dFdy(UV) * swatch).rgb * illumination;
}
