shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform vec3 dye:source_color;
uniform int part;
uniform bool young;
uniform vec3 herd=vec3(1.);
uniform bool stepping=false;
uniform mat3 foot_turn=mat3(1.);
uniform vec3 foot_shift=vec3(0.);
uniform bool hoof=false;
uniform float hinge=0.;
varying vec3 q;
varying vec3 pigment;
varying vec3 normal;
void vertex(){
 q=VERTEX;
 normal=NORMAL;
 if(stepping){
   float t=hoof?0.:smoothstep(.159,.927,q.y);
   VERTEX=mix(foot_turn*q+foot_shift,q,t);
   VERTEX.z+=4.*t*(1.-t)*hinge;
   NORMAL=normalize(mix(foot_turn*NORMAL,NORMAL,t));
 }
 pigment=OUTPUT_IS_SRGB?pow(max(COLOR.rgb,vec3(.0001)),vec3(.454545)):COLOR.rgb;
}
float grain(vec3 p){
 vec3 a=fract(p*vec3(.1031,.1067,.1177));
 a+=dot(a,a.zyx+31.141);
 return fract((a.x+a.y)*a.z);
}
float noise3(vec3 p){
 vec3 a=floor(p);
 vec3 f=smoothstep(vec3(.0),vec3(1.),fract(p));
 vec3 h=vec3(1.,0.,0.);
 return mix(mix(mix(grain(a),grain(a+h),f.x),mix(grain(a+h.yxy),grain(a+h.xxy),f.x),f.y),
 mix(mix(grain(a+h.yyx),grain(a+h.xyx),f.x),mix(grain(a+h.yxx),grain(a+1.),f.x),f.y),f.z);
}
void fragment(){
 vec3 base=pigment*dye;
 vec3 n=normalize(normal);
 vec3 f=q;
 float light=1.-smoothstep(.54,3.24,453.*length(fwidth(q)));
 float swirl=noise3(q*22.);
 float curl=noise3(q*73.+swirl);
 float speck=noise3(q*181.+.7*curl);
 float coat=0.;
 if(part==0) {
   bool leg=q.y>.0&&q.y<1.14&&abs(q.z)<.941;
   vec3 wind=mix(vec3(.12,-.31,-1.),vec3(.09,-1.,.22),(1.-smoothstep(.32,.87,q.y))*float(leg));
   wind=normalize(wind+.17*(swirl-.5));
   vec3 along=cross(n,wind);
   vec2 v=vec2(dot(q,wind),dot(q,along));
   float hair=noise3(vec3(v*vec2(111.,679.),.337)+.611*curl+swirl);
   coat=.851+.121*swirl+.089*curl+.041*speck+.179*(hair-.5)*light;
   base*=coat*(young?.775:.678);
   if(young)base=mix(base,vec3(.604,.392,.265),.179);
   base*=herd;
   ROUGHNESS=.812-.087*swirl;
   RIM=.066;
   RIM_TINT=.732;
 }else if(part==1){
   float pores=noise3(q*511.);
   base*=.643+.29*swirl+.246*pores+.13*curl;
   ROUGHNESS=.314+.23*pores+.294*(1.-smoothstep(.04,.371,pigment.x));
 }else if(part==2){
   float stripe=sin(q.y*438.+q.x*107.+.265*speck);
   base*=.842+.065*stripe+.187*swirl+.102*speck;
   ROUGHNESS=.373+.084*swirl;
 }else{
   base*=.64+.28*curl+.169*speck+.089*swirl;
   ROUGHNESS=.457;
 }
 ALBEDO=clamp(base,vec3(.001),vec3(.999));
 NORMAL=normalize(NORMAL+.041*vec3(speck-.5,light*(curl-.5),.0));
}
