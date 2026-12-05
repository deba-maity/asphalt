uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec4 dye : source_color = vec4(1.0);
uniform float relief_strength = 0.0;
uniform float burnished = 0.0;
uniform float skin = 0.0;
uniform float vertex_dye = 0.0;
uniform vec2 tile = vec2(1.0);
uniform vec2 offset = vec2(0.0);
varying vec3 daylight_color;
varying vec3 metal_light;
varying vec3 light_direction;
void vertex() {
    vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
    vec3 sun=normalize(vec3(-0.364,0.743,0.561));
    vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    vec3 eye=normalize(CAMERA_POSITION_WORLD-world);
    float ndl=dot(n,sun);
    float key=smoothstep(-0.39,0.89,ndl);
    vec3 shade=mix(vec3(0.64,0.62,0.62),vec3(0.84,0.87,0.89),n.y*0.5+0.5);
    float edge=1.0-max(0.0,dot(n,eye));
    float rim=edge*edge*edge*smoothstep(-0.12,0.52,ndl);
    daylight_color=mix(shade,vec3(1.13,1.06,0.96),key)*(1.0-.06*edge*edge*edge*edge)+vec3(rim*.057);
    daylight_color+=skin*(vec3(.090,.038,.018)*(1.0-abs(2.0*key-1.0))+vec3(.16,.13,.10)*max(0.0,dot(n,eye)));
    float glint=pow(max(0.0,dot(n,normalize(sun+eye))),18.0);
    metal_light=burnished*(glint*vec3(.27,.21,.11)+rim*vec3(.09,.07,.035));
    light_direction=vec3(dot(normalize(MODEL_NORMAL_MATRIX*TANGENT),sun),dot(normalize(MODEL_NORMAL_MATRIX*BINORMAL),sun),0.);
}
void fragment() {
    vec2 uv=UV*tile+offset;
    vec3 base=texture(pigment,uv).rgb*dye.rgb*mix(vec3(1.0),COLOR.rgb,vertex_dye);
    float fine_light=1.0;
    if (relief_strength>.001) {
        vec2 bump=(texture(relief,uv).rg*2.0-1.0)*relief_strength;
        fine_light+=.30*dot(bump,light_direction.xy);
    }
    ALBEDO=base*daylight_color*fine_light*(1.0+.055*skin)+metal_light;
}
