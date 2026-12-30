shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D chart:source_color,filter_linear_mipmap_anisotropic;
uniform vec3 dye:source_color;
uniform int region=0;
uniform bool golden=false;
uniform bool calf=false;
uniform bool buck=false;
uniform float reveal=0.;
varying vec3 world;

void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float seed(vec2 p) {
 vec3 t=fract(p.xyx*vec3(.1261,.1549,.1192));
 t+=dot(t,t.yzx+33.56);
 return fract((t.x+t.z)*t.y);
}
float hair(vec2 uv){
 vec2 a=floor(uv);
 vec2 t=smoothstep(vec2(0.),vec2(1.),fract(uv));
 return mix(mix(seed(a),seed(a+vec2(1.,0.)),t.x),mix(seed(a+vec2(0.,1.)),seed(a+1.),t.x),t.y);
}
void fragment(){
 vec2 uv=UV2;
 vec3 base=region>=8?(OUTPUT_IS_SRGB?pow(max(COLOR.rgb,vec3(.0001)),vec3(.454545)):COLOR.rgb):texture(chart,UV).rgb;
 if(region>=8)uv=UV;
 vec3 c=base*mix(dye,vec3(1.),.171);
 float f=uv.y;
 vec2 stroke=vec2(uv.x,uv.y);
 if(region==0||region==2||region==4||region==7||region>=8)stroke=stroke.yx;
 if(region==1)stroke.x-=f*.49;
 float wood=hair(stroke*vec2(157.,37.));
 float skirt=hair(stroke*vec2(327.,71.)+.673*wood);
 float aa=1.-smoothstep(.53,3.43,410.*length(fwidth(stroke)));
 float micro=(hair(stroke*vec2(899.,153.)+.684*skirt)-.5)*aa;
 float coat=.852+wood*.135+skirt*.123+micro*.233;
 float metal=.0;
 float rough=.724;
 vec3 cinnamon=golden?vec3(.828,.472,.159):buck?vec3(.463,.206,.098):calf?vec3(.798,.433,.21):vec3(.619,.314,.166);
 vec3 oat=vec3(.917,.769,.553);
 if(region>=8){
   float grain=hair(uv.yx*vec2(241.,51.)+.277*skirt);
   float wave=hair(uv.yx*vec2(47.,16.)+.34*grain);
   coat=.667+.264*grain+.17*wave+.133*micro;
   float fringe=1.-abs(dot(NORMAL,VIEW));
   c=base*(golden?vec3(.91,.78,.77):vec3(.862,.829,.837))+fringe*fringe*vec3(.051,.039,.023);
   rough=.59;
 }
 if(region==0){
   c=mix(c,base*vec3(.74,.83,.81),buck?.52:.21);
   float flank=smoothstep(.761,1.076,f);
   c*=.93+.088*flank;
 }
 if(region==1){
   vec3 under=golden?vec3(.942,.713,.34):vec3(.85,.673,.483);
   c=mix(c,cinnamon*(.667+.422*base.y),.587);
   float line=uv.x-.46*(f-1.02);
   c=mix(c,under,.449*smoothstep(.43,.538,line));
 }
 if(region==2) {
   c*=vec3(.951,.911,.918);
   float bridge=hair(uv.yx*vec2(44.,127.));
   c=mix(c,cinnamon,.152*bridge);
 }
 if(region==3){
   // Keep the haunch continuous when an atlas island crosses a light stripe.
   float near_knee=smoothstep(.122,.632,f);
   float flank=smoothstep(.558,.781,f);
   vec3 haunch=golden?vec3(.717,.374,.122):buck?vec3(.557,.266,.083):calf?vec3(.642,.286,.103):vec3(.578,.271,.097);
   vec3 upper=mix(haunch*.814,haunch*1.182,wood*.561+.394*skirt);
   c=mix(oat*.673,upper,near_knee);
   c=mix(c,c*vec3(.777,.889,1.173),smoothstep(.44,.729,f));
   c*=.791+.291*smoothstep(.117,.412,f);
   c*=.906+.072*smoothstep(.12,.78,abs(NORMAL.x));
   vec2 spots=uv*vec2(16.7,15.);
   vec2 loc=fract(spots)-.5;
   vec2 shift=vec2(seed(floor(spots)),seed(floor(spots)+.719))-.5;
   float fleck=1.-smoothstep(.076,.224,length(loc-shift*.547)+.055*skirt);
   c=mix(c,oat,flank*fleck*.896);
 }
 if(region==4){
   c=mix(c,vec3(.73,.429,.317),.355);
 }
 if(region==5){
   rough=golden?.296:.697;
   metal=golden?.391:.0;
   c=mix(c,golden?vec3(.876,.511,.153):vec3(.387,.242,.135),.49);
   c*=.689+.612*smoothstep(1.53,2.01,f);
 }
 if(region==6){
   float x=abs(uv.x)-.022;
   float y=uv.y-1.454-.313*x;
   float r=length(vec2(x/.0106,y/.0083));
   float hollow=1.-smoothstep(.55,.978,r);
   c=vec3(.046,.029,.026)*(.522+.697*skirt+.213*micro);
   c=mix(c,vec3(.006,.004,.007),hollow);
   c*=.71+.29*smoothstep(.0,.0031,abs(uv.x));
   rough=.428+.418*hollow;
 }
 if(golden && region!=6) {
  float flare=pow(max(.0,1.-abs(dot(NORMAL,VIEW))),3.64);
  c+=vec3(.249,.114,.014)*flare;
  c=mix(c,c*vec3(1.124,1.018,.89),.761);
  metal=max(metal,.059);
  rough*=.842;
 }
 ALBEDO=clamp(c*coat,vec3(.003),vec3(1.));
 if(golden && reveal>0.){
  ALBEDO+=reveal*vec3(1.,.649,.16);
  if(fract(sin(dot(floor(world*103.),vec3(21.27,74.39,36.49)))*5843.13)<reveal)discard;
 }
 METALLIC=metal;
 ROUGHNESS=clamp(rough+micro*.173-skirt*.052,.163,.933);
 NORMAL=normalize(NORMAL+vec3(.033*micro,.021*(skirt-.5),.0));
}
