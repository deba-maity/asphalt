shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D painting : source_color, filter_linear_mipmap, repeat_disable;
uniform float crown = 0.0;
uniform float foreground = 0.0;
uniform float sunset = 0.0;
varying vec3 leaf_light;
varying vec3 air;
void vertex() {
    vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    vec3 sight=CAMERA_POSITION_WORLD-p;
    vec3 sun=normalize(vec3(-.364,.743,.561));
    float tip=crown>.5?1.-UV.y:1.-fract(UV.y*2.+.0001);
    // A gust crosses a whole canopy before the lighter outer sprays respond.
    float gust=sin(dot(p.xz,vec2(.442,.731))+TIME*.903);
    float curl=sin(dot(p.xz,vec2(1.049,-1.378))+TIME*1.697);
    float wind=gust+.376*curl+.118*sin(p.y*4.18+TIME*2.043);
    float sway=tip*tip*mix(.032,.067,crown);
    VERTEX+=sway*vec3(wind,(-.101*wind*wind+.052*curl)*crown,.301*wind+.31*curl);

    vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
    float upper=smoothstep(.067,4.83,p.y);
    float direct=abs(dot(n,sun));
    float layer=smoothstep(.0,.97,COLOR.r);
    float sky=COLOR.b<.052?COLOR.g:clamp(.09+.38*upper+.51*layer,.0,1.);
    float key=.34*direct+.54*upper+.12*tip;
    float depth=mix(.576,.85,crown)+.157*tip;
    float edge=pow(clamp(dot(-normalize(sight),sun),0.,1.),4.);
    vec3 open=mix(vec3(.656,.853,.904),vec3(1.21,1.14,.81),key);
    vec3 light=open*(depth+.094*direct)*mix(.61,1.,layer);
    light+=vec3(.358,.206,.064)*edge*tip;
    if(crown>.5){
        // The blue-green lower leaves sit beneath several other sprays.
        // Full sun brings out the yellow in the tips along the skyline.
        float show=smoothstep(.06,1.,sky+.092*direct-.083*(1.-tip));
        vec3 transmission=mix(vec3(.354,.478,.694),vec3(.972,1.02,.982),show);
        light*=transmission;
        light+=vec3(.069,.112,.157)*max(.0,1.-direct)*(.96-.6*show);
    }
    leaf_light=light*mix(vec3(1.),vec3(.656,.621,.817),sunset);
    float distance_haze=smoothstep(18.,77.,length(sight));
    leaf_light*=1.-.34*distance_haze;
    air=mix(vec3(.605,.71,.744),vec3(.365,.41,.51),sunset)*(.314*distance_haze);
}
void fragment() {
    vec4 leaf=texture(painting,UV);
    float grey=dot(leaf.rgb,vec3(.227,.70,.073));
    vec3 gathering=mix(leaf.rgb,vec3(grey),.135+crown*.062);
    gathering*=mix(vec3(1.),vec3(.907,.957,1.068),crown);
    ALBEDO=gathering*leaf_light+air;
    // Only the breakable trees in the clearing share the aim camera.
    // Open the leaves close to the lens with a stable coverage pattern.
    if (foreground > 0.) {
        float rank = fract(52.982 * fract(dot(floor(FRAGCOORD.xy), vec2(.06711056,.00583715))));
        float depth = max(0., -VERTEX.z);
        float gap = smoothstep(.21, .90, length(VERTEX.xy) / max(.22, depth));
        float cover = max(gap, smoothstep(.52*foreground,foreground,depth));
        leaf.a *= step(rank,cover);
    }
    ALPHA=leaf.a;
    ALPHA_SCISSOR_THRESHOLD=.398;
}
