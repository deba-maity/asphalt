shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform vec3 dye:source_color;
uniform int part;
uniform int breed;
varying vec3 q;
varying vec3 pigment;
varying vec3 normal;
void vertex(){
 q=VERTEX;
 normal=NORMAL;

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
 vec3 p=q;
 vec3 c=dye;
 float rough=.44;
 float metal=.0;
 float relief=.0;
 float rim=pow(1.-abs(dot(NORMAL,VIEW)),2.);
 float aa=1.-smoothstep(.005,.029,length(fwidth(p)));
 float earth=noise3(p*2.34);
 float skin=noise3(p*11.+earth);
 float grain5=noise3(p*37.+skin);
 float grit=noise3(p*136.);
 float warp=noise3(p*6.+earth*.91);
 if(part==0 || part==1 || part==8 || part==10){
  vec3 base=breed==0?vec3(.041,.183,.131):breed==1?vec3(.093,.036,.068):vec3(.148,.058,.043);
  float furrow=sin(p.y*84.+warp*7.+4.*skin+grain5);
  float ripple=smoothstep(.48,.81,skin+.19*grain5);
  float vault=.74*warp+.54*earth+.261*grain5;
  c=mix(base,dye,.68);
  c*=.332+.661*earth+.591*skin+.23*grain5;
  if(breed==0){
   vec2 xy=vec2((abs(q.x)-.621*p.z)*11.,q.y*16.);
   xy+=.162*skin+.19*earth;
   xy.x+=.5*mod(floor(xy.y),2.);
   vec2 s=fract(xy)-.5;
   float d=length(s*vec2(1.,.893));
   float edge=smoothstep(.36,.531,d+.034*grain5);
   c*=1.-edge*.539;
   c=mix(c,vec3(.547,.323,.082)*(.5+.5*grain5),.57*smoothstep(.66,.79,skin));
   relief+=.713-d-.241*edge;
  }else{
   float stress=pow(max(.0,1.-abs(skin-.52)*6.),2.);
   vec3 hue=breed==1?vec3(.232,.027,.047):vec3(.146,.027,.014);
   c=mix(c,hue,.31*stress+.117*ripple);
   c*=.79+.44*warp+.21*grain5+.086*furrow;
   c+=vec3(.021,.013,.012)*smoothstep(.83,.957,grit);
   relief+=.583*ripple+.14*stress+.104*furrow+.28*grain5;
   if(part==10){
    float scars=pow(1.-smoothstep(0.,.183,abs(warp-.51)),6.);
    c+=vec3(.234,.034,.004)*scars;
    EMISSION=vec3(.241,.029,.001)*scars;
   }
  }
  if(part==1)c*=1.139;
  if(breed==2){
   c*=vec3(.632,.651,.761);
   rough=.511;
   c=mix(c,c*.461,.764*smoothstep(.621,.933,earth));
   c+=vec3(.019,.014,.019)*grit;
  }
  c+=vec3(.029,.027,.015)*rim*(.773+grain5);
  rough=.332+.221*warp+.141*grain5;
  relief+=.166*grit+.084*grain5;
 }else if(part==13){
  vec2 uv=q.xy*vec2(3.41,2.862);
  float r=length(uv);
  float angle=atan(uv.y,uv.x+.0001);
  vec2 dirs=vec2(cos(angle),sin(angle));
  float beam=noise3(vec3(dirs*51.,r*4.4));
  float ray=noise3(vec3(dirs*97.+r*.74,r*5.7));
  float fire=.248+.81*beam+.394*ray+.411*skin;
  vec3 ember=mix(vec3(.531,.048,.014),vec3(.971,.564,.073),beam*.76+.319*ray)*fire;
  float iris=(1.-smoothstep(.786,1.,r))*smoothstep(.754,.849,length(uv*vec2(2.684,1.)));
  c=mix(vec3(.016,.005,.007)+.032*skin,ember,iris);
  c*=.58+.442*smoothstep(.0,.295,.347-abs(q.y));
  EMISSION=.36*iris*c;
  rough=.168;
 }else if(part==4 || part==12){
  float stripes=sin((q.y+.136*abs(q.x))*89.+6.*skin+2.*grain5);
  float worn=warp*.56+grain5*.32+earth*.49;
  c=mix(vec3(.188,.097,.053),c*.76,smoothstep(.19,.85,worn));
  if(part==12)c=c*vec3(.221,.146,.097);
  c*=.76+.278*skin+.133*grain5+.057*stripes;
  relief=.097*stripes+.156*grain5+.102*grit;
  rough=.281+.142*skin;
 }else if(part==6 || part==11){
  c*=.293+.738*earth+.176*skin+.133*grain5;
  c*=.636+.43*smoothstep(-.6,1.6,q.z);
  relief=.161*skin+.19*grain5+.11*grit;
  rough=.178+.101*skin;
  if(breed!=2){
   rough=.291+.139*skin;
   SPECULAR=.253;
  }
 }else if(part==3 || part==9){
  float patina=.56*earth+.42*skin+.39*grain5;
  c=mix(vec3(.048,.061,.044),c,smoothstep(.096,.62,patina));
  c*=.812+.132*grain5+.175*grit;
  metal=.698;
  rough=.274+.169*skin;
  relief=.061*grit+.133*grain5;
 }else if(part==2||part==7){
  if(breed==2&&part==2)c*=vec3(.881,.418,.124);
  EMISSION=c*(part==7?.34:.277)*(.64+.72*skin);
  rough=.141;
 }else{
  c*=.46+.386*grain5;
  rough=.219;
 }
 ALBEDO=clamp(c,vec3(.003),vec3(.991));
 ROUGHNESS=rough;
 METALLIC=metal;
 NORMAL=normalize(NORMAL+vec3(dFdx(relief),dFdy(relief),.0)*(.26+.617*aa));
}
