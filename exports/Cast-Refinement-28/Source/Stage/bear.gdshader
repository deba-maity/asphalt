shader_type spatial;
render_mode cull_disabled,unshaded,fog_disabled;
uniform vec3 dye:source_color;
uniform bool muzzle;
uniform bool fibre;
varying vec3 point;
void vertex(){point=VERTEX;}
float h(vec2 p){
 vec3 x=fract(vec3(p.xyx)*vec3(.03883,.10719,.10817));
 x+=dot(x,x.yzx+11.85);
 return fract(x.x*x.y*x.z);
}
float brush(vec2 uv){
 vec2 f=fract(uv);vec2 i=floor(uv);
 vec2 mixval=smoothstep(vec2(.0),vec2(1.),f);
 float a=mix(h(i),h(i+vec2(1.,.0)),mixval.x);
 float b=mix(h(i+vec2(.0,1.)),h(i+vec2(1.,1.)),mixval.x);
 return mix(a,b,mixval.y);
}
void fragment(){
 vec3 p=point*1000.;
 vec3 n=normalize(NORMAL);
 vec3 v=normalize(VIEW);
 vec3 side=normalize(vec3(.61,.73,.64));
 vec3 back=normalize(vec3(-.79,.47,-.68));
 float top=max(.0,.429+.623*dot(n,side));
 if(fibre)top=.49+.49*dot(n,side);
 float edge=pow(max(.0,1.-abs(dot(n,v))),1.87);
 float rim=pow(max(.0,dot(n,back)),2.);
 vec2 uv=vec2(p.x+.29*p.z-.167*p.y+.00089*p.x*p.y,.128*p.y+.084*p.z);
 if(fibre)uv=vec2(UV.x*97.+3.*sin(UV.y*12.),UV.y*4.31);
 float coat=brush(.493*uv+.67*brush(uv*.19))+.71*brush(1.31*uv);
 float fuzz=brush(uv*1.153);
 float grain=h(floor(uv*3.45));
 vec3 fur=dye;
 if(fibre){
  float shade=dot(dye,vec3(.31,.56,.13));
  float collar=smoothstep(114.,152.,length(p.xz))*smoothstep(.0,43.,p.y);
  float pale=smoothstep(61.,185.,p.z)*(1.-smoothstep(54.,104.,p.y));
  float brow=smoothstep(97.,113.,p.y)*smoothstep(79.,106.,p.z);
  vec3 black=vec3(.175,.121,.093);
  vec3 gray=vec3(.419,.351,.294);
  fur=mix(black,gray,pale*.79+brow*.45);
  fur*=.604+.741*shade;
  fur+=vec3(.69,.641,.59)*(fuzz-.365)*.17;
  if(p.z>173. && p.y<.0)fur*=1.13;
 }
 if(muzzle){
  float mask=p.z+coat*6.3-.37*abs(p.x);
  float snout=smoothstep(111.,194.,mask);
  float dark=length((vec2(abs(p.x),p.y)-vec2(46.,103.))/vec2(43.,19.));
  float bridge=(1.-smoothstep(.096,1.,abs(p.x)/21.))*smoothstep(64.,101.,p.y)*(1.-smoothstep(95.,117.,p.y));
  fur=mix(fur,vec3(.571,.442,.337),min(1.,snout+.49*bridge));
  float crest=length((vec2(abs(p.x),p.y)-vec2(41.,122.))/vec2(24.,7.));
  float lower=length((vec2(abs(p.x),p.y)-vec2(52.,88.))/vec2(23.,6.));
  fur+=vec3(.118,.109,.089)*exp(-crest*crest)+vec3(.158,.128,.073)*exp(-lower*lower);
  fur*=.528+.562*smoothstep(.49,1.183,dark);
  fur+=vec3(.057,.054,.046)*smoothstep(79.,111.,p.y)*brush(uv*1.81);
 }
 fur=mix(fur,vec3(.171,.114,.098),smoothstep(.087,.21,p.y)*smoothstep(340.,561.,p.y)*.45);
 vec3 col=fur*(.424+.741*top)*(.74+coat*.279+fuzz*.11);
 col+=vec3(.95,.91,.84)*(.035*grain+.047*fuzz+.037*coat-.056);
 col+=vec3(.17,.172,.186)*pow(clamp(dot(n,normalize(v+side)),.0,1.),13.)*(.36+.47*coat);
 col+=vec3(.81,.542,.27)*rim*(.262+.51*fuzz)+vec3(.12,.131,.161)*edge*coat;
 ALBEDO=max(vec3(.0),col);
}