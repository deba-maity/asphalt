shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool hair = false;
uniform bool gold = false;
uniform float microrelief = 0.0;
uniform float vertex_tone = 0.0;
varying vec3 diffuse_tone;
varying vec3 sheen;
varying vec2 tangent_light;

void vertex() {
    vec3 normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
    vec3 position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    vec3 eye = normalize(CAMERA_POSITION_WORLD - position);
    vec3 sun = normalize(vec3(-0.46, 0.72, 0.55));
    vec3 halfway = normalize(eye + sun);
    float facing = clamp(dot(normal, eye), 0.0, 1.0);
    float direct = dot(normal, sun);
    float key = smoothstep(-0.38, 0.82, direct);
    float edge = pow(1.0 - facing, 3.0);
    tangent_light = vec2(dot(MODEL_NORMAL_MATRIX*TANGENT,sun), dot(MODEL_NORMAL_MATRIX*BINORMAL,sun));
    if (gold) {
        float angle = max(0.0, dot(normal, halfway));
        float bounce = 0.5 + 0.5*normal.y;
        diffuse_tone = mix(vec3(0.36,0.16,0.045),vec3(0.90,0.62,0.25),0.14*bounce+0.86*key);
        sheen = vec3(0.63,0.50,0.25)*(pow(angle,18.0)+0.60*pow(angle,65.0));
        sheen += vec3(0.19,0.11,0.047)*edge*key;
    } else if (hair) {
        vec3 tangent = MODEL_NORMAL_MATRIX * BINORMAL;
        tangent /= max(length(tangent), 0.0001);
        float alignment = dot(tangent, halfway);
        float crosslight = max(0.0, 1.0-alignment*alignment);
        float cover = key*smoothstep(-0.12,0.75,direct);
        float gloss = 0.047*pow(crosslight,25.0) + 0.011*pow(crosslight,5.0);
        diffuse_tone = mix(vec3(0.69,0.65,0.65),vec3(1.13,1.06,1.00),key);
        sheen = vec3(1.0,0.66,0.43)*gloss*cover + vec3(0.017,0.009,0.005)*edge*key;
    } else {
        vec3 shade = mix(vec3(0.72,0.68,0.68),vec3(0.88,0.85,0.83),0.5+0.5*normal.y);
        diffuse_tone = mix(shade,vec3(1.11,1.055,0.99),key);
        diffuse_tone += vec3(0.055,0.031,0.020)*(1.0-abs(2.0*key-1.0));
        diffuse_tone += vec3(0.047,0.041,0.035)*facing;
        float gloss = pow(max(0.0,dot(normal,halfway)),33.0);
        sheen = vec3(0.99,0.76,0.56)*(0.013*gloss+0.008*edge*key);
    }
}

void fragment() {
    vec3 paint = texture(pigment, UV).rgb;
    float grain = 1.0;
    if (microrelief > 0.0) {
        vec2 bump = texture(relief, UV).rg*2.0-1.0;
        grain += dot(bump,tangent_light)*microrelief;
    }
    ALBEDO = gold ? diffuse_tone+sheen : paint*mix(vec3(1.0),COLOR.rgb,vertex_tone)*diffuse_tone*grain+sheen;
}
