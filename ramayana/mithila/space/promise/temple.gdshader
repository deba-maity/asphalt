shader_type spatial;
render_mode unshaded,cull_disabled;
varying vec3 hair_axis;
varying vec3 direction;
void vertex(){
    float u=UV.y;
    float pulse=sin(TIME*1.61+u*3.8+UV2.y*.46);
    VERTEX+=vec3(.00065*pulse,.00003,.00042*cos(TIME*2.4-u*3.27))*u*u*step(-.2,UV2.x);
    hair_axis=MODEL_NORMAL_MATRIX*NORMAL;
    direction=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
    float edge=abs(UV.x*2.-1.);
    float id=UV2.x;
    vec3 n=normalize(hair_axis);
    vec3 v=normalize(direction);
    vec3 r=INV_VIEW_MATRIX[0].xyz;
    vec3 y=INV_VIEW_MATRIX[1].xyz;
    float t=UV.y;
    float fine=1.-smoothstep(.024,.22,fwidth(UV.x));
    float group=sin(UV.x*33.1+1.4*sin(t*6.2+1.3));
    float fibre=sin(UV.x*126.7+sin(39.*UV.x+t*3.7))+group;
    float glint=pow(max(.0,dot(n,normalize(v*.55-r*.89+y*.3))),2.1);
    float band=.47+.54*cos(t*15.3+UV.x*.61);
    vec3 h=vec3(.044,.037,.045)*(.83+edge*.22);
    h+=vec3(.071,.048,.042)*(.61+fibre*fine*.33);
    h+=vec3(.266,.186,.137)*glint*band*(.91+.18*fibre*fine);
    h+=vec3(.088,.059,.042)*smoothstep(.4,.98,t);
    if(id>.1)h=mix(h,vec3(.286,.176,.104),.52+.32*sin(id*.77));
    if(id<-.1){
        vec3 light=normalize(v-r*.68+y*.84);
        float cosine=clamp(dot(light,n),0.,1.);
        float fresnel=pow(1.-clamp(dot(n,v),.0,1.),2.);
        vec3 ref=reflect(-v,n);
        float glint19=pow(clamp(dot(ref,light),0.,1.),10.);
        float lamp19=pow(clamp(dot(ref,normalize(v+.8*r-.77*y)),0.,1.),8.);
        vec3 gilt=vec3(1.,.681,.247)*(.34+.503*cosine+.084*fresnel);
        vec3 pearl=vec3(.95,.914,.867)*(.45+.44*cosine+.116*fresnel);
        h=mix(pearl,gilt,step(-2.5,id));
        h+=vec3(.778,.713,.589)*glint19+vec3(.285,.19,.084)*lamp19;
    }
    ALBEDO=h;
}
