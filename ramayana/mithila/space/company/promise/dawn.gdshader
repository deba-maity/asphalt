shader_type spatial;
#ifdef DISTANT_GAUZE
render_mode unshaded,cull_disabled;
#else
render_mode unshaded,cull_disabled,depth_prepass_alpha;
#endif
uniform bool train=false;
varying vec3 meridian;
varying vec3 eye;
void vertex(){
    meridian=MODEL_NORMAL_MATRIX*NORMAL;
    eye=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float narrow(float x,float w,float aa){return 1.-smoothstep(w-aa,w+aa,abs(x));}
float bud(vec2 p){
    float t=atan(p.x,p.y);
    float d=length(p);
    float r=.61+.244*cos(t*6.);
    float k=narrow(d-r,.079,.097);
    float stem=narrow(d,.266,.084);
    return max(stem,k);
}
void fragment(){
    vec3 n=normalize(meridian);
    vec3 v=normalize(eye);
    vec3 right=INV_VIEW_MATRIX[0].xyz, top=INV_VIEW_MATRIX[1].xyz;
    float outside=smoothstep(-.37,.39,dot(v,n));
    float fresnel=1.-clamp(abs(dot(v,n)),0.,1.);
    vec3 key=normalize(-.82*right+.76*top+.42*v);
    float diffuse=clamp(.57+.45*dot(key,n),0.,1.);
    float back=clamp(.57+.45*dot(key,-n),0.,1.);
    float lobe=pow(clamp(dot(n,normalize(key+v)),0.,1.),8.);
    float r=UV.y;
    float u=UV.x;
    if(train){
        // Continue the two embroidered edges and the staggered floral
        // repeats at the same scale across the shoulder seam.
        u=(625.2186+972.*UV.y)*(UV.x<.5?-1.:1.);
        r=min(306.*min(UV.x,1.-UV.x),986.*(1.-UV.y));
    }
    float aa=clamp(fwidth(r)*.48,.048,1.13);
    float bar=1.-smoothstep(7.32-aa,7.32+aa,r);
    float ribbon=1.-smoothstep(14.5-aa,14.5+aa,r);
    float thread=cos(18.*u+.46*sin(3.*r))*cos(15.*r+.46*sin(1.5*u));
    float filigree=sin(2.13*u)*sin(1.472*r);
    float inner=cos(.62*u);
    float edge=max(narrow(r-.65,.45,aa),narrow(r-6.78,.39,aa));
    float bright=max(edge,narrow(r-(3.15+1.218*inner),.359,aa));
    float twin=narrow(r-(3.15-1.218*inner),.278,aa);
    float foil=clamp(.14+.31*filigree+.24*thread+.67*bright+.36*twin,0.,1.);
    float light=.492+.321*diffuse+.167*fresnel+.13*lobe+.22*back;
    vec3 warm=vec3(.839,.491,.186);
    vec3 yellow=vec3(1.056,.863,.563);
    vec3 braid=mix(warm,yellow,foil)*light+vec3(.162,.068,.01)*bright;
    vec3 scarlet=mix(vec3(.317,.036,.05),vec3(.781,.083,.097),.37*outside+.36*diffuse+.27*COLOR.r);
    scarlet*=.668+.337*COLOR.r+.116*fresnel+.056*thread;
    vec2 place=vec2(u,r);
    place.x+=floor(place.y/34.)*17.;
    place=mod(place+vec2(17.,6.),vec2(34.))-17.;
    float flower=bud(place/6.7);
    float leaf=narrow(r-10.1-1.54*sin(.34*u),.379,aa)*.82;
    float rim2=narrow(r-13.1,.31,aa);
    float motif=max(max(rim2,leaf),flower);
    float dim=1.-.153*smoothstep(14.,111.,r);
    vec3 cloth=mix(scarlet,braid,motif*.835);
    ALBEDO=mix(cloth,braid,bar)*dim;
    float coverage=mix(.477+.181*fresnel+.071*COLOR.r,.949,ribbon);
    coverage=mix(coverage,1.,max(bar,motif));
    if(train){
        float weight=smoothstep(0.,.325,UV.y);
        float gleam=pow(max(0.,dot(n,normalize(v+key))),5.);
        float ridge=clamp(dot(n,normalize(.83*right+.24*v+.18*top)),0.,1.);
        vec3 lining=vec3(.537,.017,.041)*(.194+.754*diffuse+.17*back+.12*lobe);
        lining+=vec3(.148,.032,.018)*gleam+.093*ridge*vec3(.83,.113,.074);
        float repeat_gold=sin(2.74*u+.164*r)*sin(2.1*r-.103*u);
        float leaf_rim=narrow(r-17.8-1.61*cos(.269*u),.507,aa);
        float repeat_edge=narrow(r-21.2,.615,aa);
        float finish=max(max(bar,motif),max(leaf_rim*.87,repeat_edge));
        vec3 fine_gold=braid*(.986+.118*repeat_gold);
        ALBEDO=mix(ALBEDO,mix(lining,fine_gold,finish),weight);
        coverage=mix(coverage,.99,weight);
    }
#ifdef DISTANT_GAUZE
    if(fract(dot(floor(FRAGCOORD.xy),vec2(.75487767,.56984029)))>coverage){discard;}
#else
    ALPHA=coverage;
#endif
}
