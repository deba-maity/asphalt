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
 // Stream the coat away from the bridge, tapering towards the mouth.
 // Fibre surfaces carry the comb coordinates of each actual guide hair.
 float spread=tanh(p.x*.016)*smoothstep(37.,125.,p.z);
 vec2 uv=vec2(p.x+.119*p.z+.089*p.y,.166*p.y-.041*p.z);
 if(muzzle){
  uv.x=p.x+spread*(.384*p.y-.207*p.z+6.3*sin(.053*p.y+.006*abs(p.x)));
  uv.y=.186*p.y+.061*p.z-.049*abs(p.x);
 }
 uv.x+=1.31*sin(p.y*.071+p.z*.054)+2.19*brush(p.xy*.069);
 if(fibre)uv=vec2(UV.x*49.+1.03*sin(UV.y*8.9),UV.y*3.31);
 float coat=.68*brush(.471*uv+.74*brush(uv*.184))+.32*brush(1.13*uv);
 float fuzz=brush(uv*1.389);
 float grain=h(floor(uv*3.45));
 vec3 fur=dye;
 if(fibre){
  float shade=dot(dye,vec3(.31,.56,.13));
  float pale=smoothstep(84.,193.,p.z)*(1.-smoothstep(27.,103.,p.y));
  float frosted=smoothstep(104.,131.,p.y)*smoothstep(84.,103.,p.z);
  vec3 black=vec3(.117,.082,.066);
  vec3 gray=vec3(.398,.349,.305);
  fur=mix(black,gray,pale*.616+frosted*.39);
  fur*=.683+1.24*shade;
  fur+=vec3(.69,.641,.59)*(fuzz-.46)*.127;
  if(p.z>175. && p.y<.0)fur*=1.13;
 }else if(muzzle){
  float mask=p.z+coat*5.1-.37*abs(p.x);
  float snout=smoothstep(104.,204.,mask);
  float dark=length((vec2(abs(p.x),p.y)-vec2(48.,101.))/vec2(47.,21.));
  float bridge=(1.-smoothstep(.096,1.,abs(p.x)/24.))*smoothstep(64.,101.,p.y)*(1.-smoothstep(95.,117.,p.y));
  fur=mix(vec3(.104,.071,.061),vec3(.41,.328,.264),min(1.,snout+.312*bridge));
  float crest=length((vec2(abs(p.x),p.y)-vec2(42.,122.))/vec2(24.,7.));
  float lower=length((vec2(abs(p.x),p.y)-vec2(56.,83.))/vec2(26.,7.));
  fur+=vec3(.097,.084,.072)*exp(-crest*crest)+vec3(.119,.093,.069)*exp(-lower*lower);
  fur*=.394+.606*smoothstep(.43,1.08,dark);
  fur+=vec3(.049,.041,.036)*smoothstep(92.,131.,p.y)*brush(uv*1.41);
 }else{
  fur=mix(fur,vec3(.108,.069,.059),smoothstep(341.,523.,p.y)*.497);
 }
 float light=.364+.702*top;
 float strand=.764+.371*coat+.087*fuzz;
 vec3 col=fur*light*strand;
 col+=vec3(.95,.91,.84)*(.019*grain+.037*fuzz+.029*coat-.0425);
 float sheen=pow(clamp(dot(n,normalize(v+side)),.0,1.),14.);
 col+=vec3(.143,.141,.163)*sheen*(.217+.38*coat);
 col+=vec3(.81,.542,.27)*rim*(.183+.31*fuzz)+vec3(.07,.085,.11)*edge*coat;
 ALBEDO=max(vec3(.0),col);
}
