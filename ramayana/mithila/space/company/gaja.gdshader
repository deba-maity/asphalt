shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform vec3 dye:source_color;
uniform int part;
uniform bool war;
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

// part 0 torso, 1 head, 2 limbs, 3 trunk, 4 ear, 5 banner
void fragment(){
 float value=UV.x;
 if(part==3||part==4)value=1.;
 vec3 c=dye*pigment;
 float metal=.0;
 float rough=.764;
 vec3 p=q;
 float relief=.0;
 float aa=1.-smoothstep(.44,3.1,226.*length(fwidth(p)));
 float grit=noise3(p*126.1);
 float grain5=noise3(p*47.3+.451*grit);
 float tone=noise3(p*8.34+.511*grain5);
 if(value>.5 && value<1.5){
   vec3 fog=war?vec3(.266,.207,.202):vec3(.327,.283,.274);
   float shade=clamp(dot(c,vec3(.47,.29,.24))/.363,.42,1.24);
   if(part==3||part==4)shade=1.;
   c=fog*(.684+.256*shade+.158*tone);
   vec3 d=p+tone*.071+grain5*.017+grit*.006;
   float tr=abs(sin((d.y+(part==3?.0:.11)*d.x)*(part==3?69.311:36.1)));
   float furrow=1.-smoothstep(.014,.346,tr);
   float ripple=1.-smoothstep(.01,.227,abs(sin(32.38*d.z+47.56*d.x)));
   float folded=part==4?.21:part==0?.27:part==2?.72:part==1?.493:.591;
   float corrugated=furrow*folded+ripple*.21;
   float island=smoothstep(.616,.837,.77*grit+.23*grain5);
   if(part==3||part==4||part==1){
    float mask=part==1?smoothstep(.318,.673,abs(q.x)):(part==4?.65:.76);
    c=mix(c,vec3(.628,.371,.258),island*mask);
   }
   c*=.781+.128*tone+.181*grain5+.089*grit-.201*corrugated;
   if(part==3)c*=.872;
   rough=.896-.107*grit;
   relief=(.34*tone+.37*grit+.496*grain5-.317*corrugated);
 }else if(value>2.5){
   c*=.741+.261*grit+.167*grain5;
   vec3 h=vec3(18.*q.z,31.*q.y,21.*q.x);
   float silk=pow(abs(cos(h.x+h.z*.3)*sin(h.y-.34*h.x)),8.);
   if(part==0)c=mix(c,vec3(.822,.543,.263),silk*.517);
   rough=.571;
 }else if(value>1.5){
   c=vec3(.894,.493,.146)*(.713+.278*tone+.21*grain5+.111*grit);
   metal=.594;
   rough=.334;
 }else if(part==1 && q.z>.725) {
   c*=vec3(.863,.831,.779)*(.78+.264*grain5+.084*grit);
   float striae=cos(121.*q.y+q.z*7.+grain5*.96);
   c+=vec3(.031,.023,.014)*striae;
   rough=.363;
 }else{c*=.68+.154*grit+.24*grain5;}
 ALBEDO=clamp(c,vec3(.007),vec3(1.));
 METALLIC=metal;
 ROUGHNESS=rough;
 NORMAL=normalize(NORMAL+vec3(dFdx(relief),dFdy(relief),.0)*(.43+.47*aa));
}
