shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform int breed;
uniform int part;

varying vec3 q;
varying vec3 pigment;
varying vec3 normal;
void vertex(){
 q=VERTEX;
 normal=NORMAL;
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
 float g=round(UV.x);
 vec3 c=pigment;
 float metal=.0;
 float rough=.632;
 float height=.0;
 vec3 p=q;
 float h=noise3(q*vec3(5.,6.,8.));
 float grain5=noise3(q*41.);
 float grit=noise3(q*254.);
 float aa=1.-smoothstep(.001,.004,length(fwidth(q)));
 if(g==4.){
   // Dapples fade towards the poll and inner leg.
   if(part==1)p+=vec3(0.,1.31,.65);
   float skin=.0;
   if(part==1){
     float blaze=(breed==1?.044:breed==2?.014:.0);
     float width=blaze*(.451+1.24*smoothstep(1.86,2.096,p.y))+.005*(grain5-.61)+.003*sin(p.y*35.);
     float stripe=(1.-smoothstep(width-.006,width+.007,abs(p.x+.007*sin(14.*p.y))))*smoothstep(1.735,1.875,p.y)*smoothstep(1.553,1.733,p.z);
     if(breed==2)stripe*=smoothstep(1.971,2.013,p.y);
     if(breed!=0)c=mix(c,vec3(.621,.534,.405),stripe);
     float orbit=length((abs(q)-vec3(.174,.698,.927))*vec3(1.23,1.724,1.17));
     float eye=1.-smoothstep(.049,.089,orbit+.014*(h-.46));
     float nose=smoothstep(1.652,1.902,p.z-.9*(p.y-1.9)+.036*grain5-.322);
     skin=max(eye*.69,nose);
     c=mix(c,vec3(.046,.037,.034)*(.661+grain5*.623),skin);
     c+=smoothstep(.79,.931,grit)*nose*.031;
   }
   float dapples=0.;
   vec3 d=p*vec3(17.,19.,14.)+1.464*h+.379*grain5;
   for(int i=-1;i<2;i++)for(int j=-1;j<2;j++){
     vec2 offset=vec2(float(i),float(j));
     vec2 mid=offset+vec2(grain(vec3(floor(d.yz)+offset,1.)),grain(vec3(floor(d.yz)+offset,2.)));
     dapples=max(dapples,1.-smoothstep(.031,.561,length(mid-fract(d.yz))));
   }
   float fade=part==0?smoothstep(1.13,1.53,p.y)*(1.-smoothstep(-.34,.974,p.z)):0.;
   float phase=part<=2?(p.z+.48*p.y):p.y;
   vec3 st=vec3(p.x,p.y-.412*p.z,phase);
   float fiber=noise3(st*(part<=2?vec3(368.,417.,71.):vec3(351.,380.,54.))+h*9.);
   float surface=(mix(.5,fiber,aa)-.5)*.282+(grain5-.5)*.148+(h-.5)*.119;
   c*=.911+surface+fade*(.196*dapples-.043);
   if(breed==1)c*=vec3(1.14,1.32,1.37);
   if(breed==2)c=c*vec3(.779,1.04,1.26)+vec3(.006,.007,.012);
   float sheen=1.-abs(dot(NORMAL,VIEW));
   c+=vec3(.035,.027,.018)*sheen*sheen*(.863+surface*2.);
   height=surface*.76+.068*grit;
   rough=.441+surface*.34+.123*skin;
 }else if(g==2.){
   c=vec3(.925,.476,.106)*(.743+.25*grain5+.236*grit);
   metal=.728;
   rough=.326;
 }else if(g==3.||g==1.){
   float z=length(q.xz);
   float stitch=part==0?abs(sin((q.z+.46*q.x)*48.)*cos((q.y+.5*q.x)*53.)):0.;
   c=mix(c,vec3(.934,.52,.164),.831*smoothstep(.839,.96,stitch));
   if(breed==2)c*=vec3(.72,.65,.83);
   c*=.71+.43*grain5+.137*grit;
   rough=.481;
   height=.133*aa*grit;
 }else if(g==5.){
   rough=.215;
 }else{
   rough=.571-.217*step(6.5,g);
   c*=.601+.367*grain5+.31*grit;
 }
 ALBEDO=clamp(c,vec3(.005),vec3(1.));
 METALLIC=metal;
 ROUGHNESS=rough;
 NORMAL=normalize(NORMAL+vec3(dFdx(height),dFdy(height),.0)*.812);
}