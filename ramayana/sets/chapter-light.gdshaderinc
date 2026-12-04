uniform sampler2D pigment : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D emission_mask : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 dye : source_color = vec4(1.0);
uniform vec4 emitted : source_color = vec4(0.0,0.0,0.0,1.0);
uniform vec4 uv_transform = vec4(1.0,1.0,0.0,0.0);
uniform vec3 key_direction = vec3(.42,.77,.47);
uniform vec3 fill_direction = vec3(-.55,.35,-.76);
uniform vec3 key_rgb = vec3(.82,.72,.52);
uniform vec3 sky_rgb = vec3(.53,.60,.64);
uniform vec3 fill_rgb = vec3(.15,.20,.25);
uniform float cutoff = .4;
uniform float relief_strength = 0.0;
uniform float roughness = .8;
uniform float metallic = 0.0;
uniform float wind = 0.0;
uniform float ink = .55;
uniform float fine_light = 0.0;
uniform float skin_wrap = 0.0;
uniform float woven = 0.0;
uniform bool portrait = false;
uniform bool vertex_pigment = false;
uniform bool forest_light = false;
uniform bool thin_leaf = false;
#include "res://sets/grove-canopy-light.gdshaderinc"
varying vec3 base_light;
varying vec3 view_key;
varying float rim;

void vertex() {
    UV = UV * uv_transform.xy + uv_transform.zw;
    if (wind > 0.0) {
        vec3 p = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
        float gust = sin(p.x*.41+p.z*.29+TIME*1.50);
        float flutter = sin(p.z*1.81-p.x*.66+TIME*2.67);
        float sail = wind * (.24 + .76 * (1.0 - clamp(UV.y,0.,1.)));
        VERTEX.x += sail * (gust + flutter*.18);
        VERTEX.z += sail * (gust*.31 - flutter*.27);
    }
    vec3 N = normalize(MODEL_NORMAL_MATRIX * NORMAL);
    float nl = dot(N,key_direction);
    // Soft planes give cheekbones, folds and antlers distinct silhouettes in motion.
    float face_light = mix(max(nl,0.), smoothstep(-.16,.73,nl), .38);
    float top = dot(N,vec3(0.,1.,0.))*.12+.88;
    float sun = forest_light ? canopy_sun((MODEL_MATRIX*vec4(VERTEX,1.)).xyz) : 1.;
    base_light = sky_rgb*top*mix(.93,1.,sun) + key_rgb*face_light*mix(.49,1.,sun) + fill_rgb*max(dot(N,fill_direction),0.);
    if (thin_leaf) {
        float translucence = .13*max(0.,-nl)*(.45+.55*sun);
        base_light = base_light*vec3(.90,.91,.89)+vec3(.72,.83,.45)*translucence;
    }
    base_light += vec3(.13,.071,.044)*skin_wrap*(1.-smoothstep(-.74,.49,nl));
    vec3 eye = normalize(CAMERA_POSITION_WORLD - (MODEL_MATRIX*vec4(VERTEX,1.)).xyz);
    rim = pow(1.-clamp(dot(N,eye),0.,1.),3.) * smoothstep(-.18,.70,nl);
    view_key = mat3(VIEW_MATRIX) * key_direction;
}

void fragment() {
    vec4 texel = texture(pigment,UV) * dye;
#ifdef CHAPTER_CUTOUT
    if (texel.a < cutoff) discard;
#endif
    vec3 occlusion = vertex_pigment ? COLOR.rgb : vec3(1.0);
    // A shadow baked under a resting arm opens as the shoulder reaches forward.
    occlusion = mix(occlusion,vec3(1.),skin_wrap*.65+woven*.23);
    vec3 pigment_rgb = texel.rgb * occlusion;
    if (thin_leaf) pigment_rgb = mix(vec3(dot(pigment_rgb,vec3(.23,.65,.12))),pigment_rgb,.90)*vec3(.965,.98,.925);
    vec3 N = normalize(NORMAL);
    vec3 light = base_light;
    if (relief_strength > .001) {
        vec2 bend = (texture(relief,UV).rg*2.-1.)*relief_strength;
        vec3 relief_normal = normalize(mat3(TANGENT,BINORMAL,NORMAL)*vec3(bend,sqrt(max(.1,1.-dot(bend,bend)))));
        light += key_rgb*(max(dot(relief_normal,view_key),0.)-max(dot(N,view_key),0.))*(.58+.32*fine_light);
        N = relief_normal;
    }
    float gleam = pow(max(dot(N,normalize(view_key + VIEW)),0.), mix(64.,13.,roughness));
    vec3 color = pigment_rgb*light + mix(vec3(.034),pigment_rgb,metallic)*gleam*(1.-.5*roughness)*key_rgb;
    color += rim*ink*(vec3(.18,.137,.068)+.16*pigment_rgb);
    color += woven*rim*(vec3(.028,.022,.018)+.19*pigment_rgb);
    if (portrait) {
        // The eye discs occupy a common, disjoint atlas island on these scanned heads.
        vec2 disc=(UV-vec2(.263,.932))*vec2(17.7,17.5);
        float cornea=1.-smoothstep(.89,1.,length(disc));
        vec3 half_ray=normalize(view_key + VIEW);
        float catch_light=pow(max(dot(N,half_ray),0.),116.);
        color += cornea*(.11*pigment_rgb+.56*catch_light*key_rgb);
    }
    if (dot(emitted.rgb,vec3(1.)) > .001) color += emitted.rgb*texture(emission_mask,UV).rgb;
    float luma = dot(color,vec3(.2126,.7152,.0722));
    ALBEDO = max(vec3(0.),mix(vec3(luma),color,1.07));
}
