shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float clock = 0.;
varying vec3 ink;
void vertex(){
    float beat=INSTANCE_CUSTOM.y;
    float phase=INSTANCE_CUSTOM.x;
    // UV and UV2 contain the displacement between two skinned GLB poses.
    float w=.5+.499*sin(phase+clock*beat);
    VERTEX+=w*vec3(UV,UV2.x);
    ink=COLOR.rgb*mix(vec3(.86,.95,1.),vec3(1.11,.97,.86),INSTANCE_CUSTOM.z);
}
void fragment(){
    vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
    float f=max(.0,dot(n,normalize(vec3(-.54,.815,.43))));
    vec3 colour=ink*(.62+.21*n.y+.77*f)+vec3(.12,.084,.037)*pow(f,8.)*COLOR.a;
    ALBEDO=OUTPUT_IS_SRGB?pow(max(vec3(.0),colour),vec3(.455)):colour;
}
