shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
varying vec3 illumination;
varying vec2 tile_origin;
varying vec3 stone_pos;
varying float surface;
uniform bool lantern_light = false;
uniform float bonfire = 0.;

// The static city uses one material across stone, copper, fired clay, paint and windows.
// Every visible actor keeps its own full-rate skeletal and surface detail.
void vertex() {
    float tile = floor(UV2.x);
    surface = tile;
    stone_pos = VERTEX;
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
    vec3 pigment = textureGrad(sheet, p, dFdx(UV) * swatch, dFdy(UV) * swatch).rgb;
    vec3 body = pigment * illumination;
    if (lantern_light) {
        vec3 n = normalize(cross(dFdx(stone_pos),dFdy(stone_pos))+vec3(.000001));
        vec2 face = abs(n.x) > abs(n.z) ? stone_pos.zy : stone_pos.xy;
        vec2 course = face*vec2(.793,1.78);
        course.x += .5*mod(floor(course.y),2.);
        vec2 gap = fract(course);
        vec2 seam = smoothstep(vec2(.005),vec2(.026)+min(fwidth(course),vec2(.09)),min(gap,1.-gap));
        float mortar = seam.x*seam.y;
        float highlight = max(.0,dot(n,normalize(vec3(-.63,.62,-.47))));
        float top = smoothstep(.34,.89,abs(n.y));
        float wick = .913+.064*sin(2.61*TIME+stone_pos.z);
        float falloff = .64+.36*smoothstep(-5.94,-1.17,stone_pos.y);
        vec3 gold = vec3(.989,.463,.109);
        if(surface==9.){
            body = mix(body,vec3(.232,.184,.173),.39)*(.706+.334*mortar);
            body += vec3(.061,.041,.019)*smoothstep(.87,.971,gap.y)*mortar;
        }
        if(surface==7.)body += gold*wick*smoothstep(.182,.679,pigment.r)*.636;
        if(surface==8.)body += gold*wick*pigment.r*.25;
        body *= falloff*(.913+.232*highlight);
        body += pigment*(vec3(.123,.157,.277)*(.58*top+.571*highlight)+gold*bonfire*.327*wick);
        body += gold*wick*.044*(1.-smoothstep(-3.02,-.76,stone_pos.y));
    }
    ALBEDO = body;
}
