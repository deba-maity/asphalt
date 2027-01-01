shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
varying vec3 illumination;
varying vec2 tile_origin;
varying vec3 stone_pos;
varying flat float surface;
varying vec3 towards_eye;
// One linear atlas in street coordinates spans all seven roof heights.
// Other stages using this sheet keep the black (unobstructed) default.
uniform sampler2D moon_map : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform bool lantern_light = false;
uniform float bonfire = 0.;

// The static city uses one material across stone, copper, fired clay, paint and windows.
// Every visible actor keeps its own full-rate skeletal and surface detail.
void vertex() {
    float tile = floor(UV2.x);
    surface = tile;
    stone_pos = VERTEX;
    towards_eye = CAMERA_POSITION_WORLD - (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    tile_origin = vec2(mod(tile, 4.0), floor(tile / 4.0)) * 0.25;
    vec3 n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
    float sun = max(0.0, dot(n, vec3(-0.684, 0.423, -0.595)));
    float flutter = 1.0 + 0.052 * (sin(TIME * 1.7) + 0.44 * sin(TIME * 4.3));
    illumination = COLOR.rgb * (vec3(0.48, 0.46, 0.50) * (0.88 + 0.12 * n.y)
            + vec3(0.70, 0.45, 0.31) * sun * flutter);
    if (tile == 7.0) { illumination += vec3(0.266, 0.145, 0.079); }
    if (tile == 8.0) { illumination += vec3(0.090, 0.053, 0.027); }
}

// Resolve a curved clay course, a copper seam or a set of glazed tiles
// from the existing roof coordinates. Fade subpixel ridges into the atlas.
vec3 roof_finish(vec3 base, vec3 pigment, vec3 n, vec3 eye, float wick) {
    vec2 scale = surface == 4. ? vec2(5.43,3.42) : vec2(1.72,1.74);
    vec2 cell = stone_pos.xz * scale;
    vec2 spread = fwidth(cell);
    vec2 uv = fract(cell);
    vec2 gap = min(uv,1.-uv);
    vec2 seam = smoothstep(vec2(.004),vec2(.042)+min(spread,vec2(.171)),gap);
    float near_fade = 1.-smoothstep(.19,.61,max(spread.x,spread.y));
    float arch = sin(uv.x*6.283185);
    float curl = surface == 4. ? .354 : .058;
    float roll = (1.-seam.y) * sign(uv.y-.5);
    vec3 faced = normalize(vec3(n.x+arch*curl*near_fade,abs(n.y),n.z+roll*.21*near_fade));
    float moon = max(.0,dot(faced,normalize(vec3(-.557,.67,-.496))));
    vec3 reflect_sky = reflect(-eye,faced);
    float high = smoothstep(-.06,.96,reflect_sky.y);
    float rim = pow(1.-clamp(dot(eye,faced),.0,1.),3.);
    float shine = surface == 4. ? .164 : (surface == 13. ? .081 : .63);
    float bronze = 1.-smoothstep(.03,.287,abs(reflect_sky.y-.077));
    float lip = 1.-smoothstep(.016,.083+spread.y,uv.y);
    float variation = .5+.5*sin(dot(floor(cell),vec2(1.952,13.311)));
    float relief = (.77+.23*seam.x*seam.y+.14*lip)*(.88+.191*variation);
    base *= mix(1.,relief,near_fade)*(.83+.31*moon);
    base += pigment*vec3(.327,.454,.867)*(.27+moon*.451);
    vec3 sky = vec3(.181,.273,.51)*(.32+.68*high);
    vec3 glow = vec3(.642,.277,.077)*bronze*wick*(.739+.66*bonfire);
    vec2 chart = (stone_pos.xz+vec2(8.,40.))/vec2(16.,48.);
    vec3 light = texture(moon_map,chart).rgb;
    vec3 received = (base + (sky+glow)*shine*(.26+.89*rim));
    received *= (1.-.63*light.r)*(1.-.364*light.g);
    float warmth = light.b*wick*(1.+.55*bonfire);
    return received + vec3(1.,.472,.163)*warmth*(.202+.695*pigment+.26*shine);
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
        if(surface==7.){
            float opening = smoothstep(.167,.646,pigment.r);
            float through = smoothstep(.0,.17,fract(UV.y))*(1.-smoothstep(.88,1.,fract(UV.y)));
            body += gold*wick*opening*(.432+.377*through);
        }
        if(surface==8.)body += gold*wick*pigment.r*.25;
        body *= falloff*(.913+.232*highlight);
        body += pigment*(vec3(.123,.157,.277)*(.58*top+.571*highlight)+gold*bonfire*.327*wick);
        body += gold*wick*.044*(1.-smoothstep(-3.02,-.76,stone_pos.y));
        if ((surface == 4. || (surface >= 12. && surface <= 14.)) && top > .001) {
            body = mix(body,roof_finish(body,pigment,n,normalize(towards_eye),wick),top);
        }
        float haze = smoothstep(10.,54.,length(towards_eye));
        body = mix(body,vec3(.139,.163,.273)+bonfire*vec3(.249,.047,.015),.46*haze);
    }
    ALBEDO = body;
}
