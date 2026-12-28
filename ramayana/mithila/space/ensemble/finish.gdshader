shader_type spatial;
render_mode unshaded,cull_disabled;
varying vec3 locus;
varying vec3 surface;
varying float weight;
void vertex(){
    locus=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    surface=VERTEX;
    weight=COLOR.a;
}
void fragment(){
    vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
    vec3 v=normalize(CAMERA_POSITION_WORLD-locus);
    n*=sign(dot(n,v));
    vec3 dye=COLOR.rgb;
    vec3 key=normalize(vec3(-.48,.81,.47));
    vec3 r=reflect(-v,n);
    float rim=pow(1.-max(0.,dot(v,n)),3.);
    float spot=pow(max(0.,dot(r,key)),31.);
    float halo=pow(max(0.,dot(r,normalize(vec3(.78,.093,.686)))),19.);
    float glint=pow(max(0.,dot(r,normalize(vec3(.114,.51,-.816)))),7.);
    float edge=clamp(1.28*weight,.0,1.);
    float micro=.976+.024*sin(981.*surface.x)*sin(1771.*surface.y+surface.z*121.);
    vec3 final_value=dye*(.493+.514*max(.0,dot(key,n))+.15*n.y)*micro;
    final_value+=mix(vec3(.97,.88,.74),dye,.28)*(.064+.96*edge)*(spot+halo*.56+.31*glint+rim*.31);
    ALBEDO=OUTPUT_IS_SRGB?pow(max(vec3(.0),final_value),vec3(.455)):final_value;
}