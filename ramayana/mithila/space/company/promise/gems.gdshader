shader_type spatial;
render_mode unshaded,cull_disabled;
varying vec3 normal;
varying vec3 view;
void vertex(){
    normal=MODEL_NORMAL_MATRIX*NORMAL;
    view=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
    vec3 v=normalize(view);
    vec3 n=normalize(normal);
    vec3 up=INV_VIEW_MATRIX[1].xyz;
    vec3 right=INV_VIEW_MATRIX[0].xyz;
    vec3 key=normalize(v*.86+up*.832-right*.739);
    vec3 lamp=normalize(v*.61+right*.925+.14*up);
    float m=COLOR.r;
    float diffuse=clamp(.47+.506*dot(n,key),.0,1.);
    float nv=clamp(dot(n,v),0.,1.);
    float fres=pow(1.-nv,2.);
    vec3 r=reflect(-v,n);
    float crown=clamp(dot(r,key),0.,1.);
    float edge=clamp(dot(r,lamp),0.,1.);
    float sky=.475+.455*dot(r,up);
    float shade=clamp(.476+.482*dot(n,up),.0,1.);
    float soft=pow(crown,8.);
    float aa=clamp(fwidth(crown)*1.45,.0,1.);
    float hot=pow(crown,mix(53.,12.,aa));
    float kick=pow(edge,mix(39.,9.,aa));
    float line=pow(1.-abs(dot(r,up)-.125)*.737,6.);
    vec3 sun=vec3(1.,.934,.841)*hot+vec3(.867,.653,.439)*kick;
    vec3 room=vec3(.157,.071,.022)+vec3(.616,.368,.115)*(.61*sky+.41*diffuse);
    room+=vec3(.279,.208,.082)*line+vec3(.145,.076,.057)*shade;
    room+=vec3(.201,.117,.056)*fres+vec3(.58,.487,.266)*soft+sun;
    if(m>.20 && m<.46){
        float irid=pow(clamp(dot(r,normalize(-up+.2*v)),0.,1.),3.);
        room=vec3(.904,.902,.87)*(.256+.451*diffuse+.134*shade)+vec3(.076,.084,.102)*fres;
        room+=vec3(.173,.111,.079)*irid+vec3(.186,.173,.162)*soft+sun*.632;
    }else if(m>.46){
        float angle=atan(dot(n,up),dot(n,right));
        float facet=.521+.365*cos(angle*12.4+nv*.47);
        vec3 hue=m>.63?vec3(.014,.451,.319):vec3(.651,.012,.054);
        float back=pow(clamp(dot(n,-up),0.,1.),1.28);
        room=hue*(.325+.246*sky+.17*shade+.62*back+.136*facet);
        room+=hue*.37*line+vec3(.088,.055,.036)*fres;
        room+=sun*.728+vec3(.187,.213,.22)*soft;
    }
    vec3 bright=max(vec3(0.),room-.856);
    ALBEDO=room-bright+bright/(1.+bright*3.159);
}
