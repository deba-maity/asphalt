shader_type spatial;
render_mode unshaded, cull_disabled;
uniform int part=0;
uniform bool lanka=false;
uniform int fit=0;
#include "res://mithila/space/company/filigree.gdshaderinc"
uniform vec3 inlay=vec3(.023,.203,.154);
varying vec3 world;
varying vec3 metal_uv;
void vertex(){
 if(fit==1){
  float shoulder=smoothstep(1.31,1.54,VERTEX.y);
  float side=1.-smoothstep(-.14,.02,VERTEX.x);
  VERTEX.z+=sign(VERTEX.z)*(.009+.009*shoulder*side);
  VERTEX.y+=.014*shoulder*side;
  VERTEX.x-=.009*shoulder*side;
 }else if(fit==2){
  // Leave both clasps in place and clear the sash at the lowest beads.
  float drop=1.-smoothstep(1.34,1.54,VERTEX.y);
  VERTEX.z+=.033*drop*smoothstep(.04,.134,VERTEX.z);
 }
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 metal_uv=VERTEX;
}
float shine(vec3 view,vec3 light,float size){return pow(clamp(dot(view,normalize(light)),.0,1.),size);}
void fragment(){
 vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
 vec3 v=normalize(CAMERA_POSITION_WORLD-world);
 float sheen=pow(clamp(1.-abs(dot(v,n)),.0,1.),3.);
 float hammered=sin(1149.*metal_uv.x+1.79*sin(metal_uv.y*829.))*sin(metal_uv.z*611.+metal_uv.y*634.);
 float grain=fract(52.982*fract(dot(floor(metal_uv.xy*3015.),vec2(.06711,.00583))));
 vec3 r=reflect(-v,n);
 float lantern=shine(r,vec3(.917,-.14,-.643),23.);
 float hot=shine(r,vec3(-.81,.84,.37),48.);
 float soft=shine(r,vec3(-.831,.63,.312),5.);
 float halo=shine(r,vec3(.79,.24,.47),3.);
 float shade=clamp(.413+.608*dot(n,normalize(vec3(-.67,.66,.433))),.0,1.);
 float burnt=pow(clamp(dot(n,normalize(vec3(1.,.31,-.76))),0.,1.),2.);
 float back=clamp(.33+.69*dot(n,normalize(vec3(.371,.109,.983))),.0,1.);
 float glint=.156*hammered+.144*(grain-.5);
 float reflection=smoothstep(.225,.321,r.y+.201*r.z+.14*r.x+.334*glint);
 vec3 gold=vec3(.593,.312,.095)*(.261+.594*shade+.087*back);
 gold+=vec3(.192,.112,.04)*reflection;
 gold+=vec3(.916,.468,.192)*(burnt*.466+.84*lantern+halo*.21);
 gold+=vec3(.942,.761,.456)*(.57*soft+hot*.714+sheen*.23);
 gold*=1.+glint*.469;
 if(part==0)gold*=vec3(.691,.572,.523);
 if(part==2)gold=gold*vec3(1.15,1.328,1.41)+vec3(.112,.089,.053);
 if(part==8)gold*=vec3(.857,.866,.864);
 if(part==3 || part==9){
  float centre=pow(max(.0,dot(n,v)),5.);
  float ruby=smoothstep(.0,.197,-n.y-.028);
  gold=vec3(.147,.007,.029)+vec3(.374,.047,.043)*centre*(.473+.527*shade)+vec3(.255,.026,.006)*ruby;
  gold+=vec3(.2,.056,.014)*burnt;
  gold+=vec3(1.,.804,.642)*(hot*1.28+.198*sheen+.083*soft+.678*lantern);
  if(part==9)gold+=vec3(.556,.251,.079);
 }
 if(part>=4 && part<=7){
  vec3 steel=part==5?vec3(.253,.008,.033):vec3(.065,.049,.083);
  if(part==7)steel=vec3(.075,.031,.022);
  if(part==4)steel=vec3(.041,.033,.043);
  gold=steel*(.819+.6*shade+glint)+vec3(.168,.077,.037)*burnt;
  float varnish=part==6?1.:(part==4?.146:.21);
  gold+=varnish*vec3(.547,.663,.798)*(.063*reflection+.3*soft+.313*hot+.159*sheen);
  gold+=vec3(.85,.34,.061)*(.177*halo+.917*lantern)*varnish;
 }
 if(part>=10){
  vec3 colour=pow(max(inlay,vec3(.0001)),vec3(.57));
  if(part==10){
   float caustic=pow(max(.0,dot(-n,normalize(vec3(-.614,.871,-.212)))),3.);
   gold=colour*(.267+.39*back+.131*shade+.96*caustic);
   gold+=vec3(.341,.437,.458)*(.189*reflection+.351*sheen+.223*soft);
   gold+=vec3(1.,.981,.898)*(hot*1.2+lantern*.876);
  }else{
   float tree=sin(metal_uv.z*1182.+sin(metal_uv.y*136.)*.951+metal_uv.x*43.+hammered*.141);
   float lac=part==13?.23:.049;
   vec3 dye=mix(colour,part==13?vec3(.362,.061,.046):vec3(.362,.112,.043),.321);
   gold=dye*(.39+.499*shade+.254*back+.18*glint+tree*.023);
   gold+=vec3(.813,.689,.446)*(lac*(.33*reflection+.376*hot+.41*soft)+.143*sheen+.199*lantern);
  }
 }
 if(lanka){
  float flutter=.042*sin(TIME*1.27)+.062*sin(TIME*1.943+.79);
  vec3 lamp=normalize(vec3(.611,.164,-.727));
  vec3 arch=normalize(vec3(-.379,.61,.629));
  vec3 amber=vec3(1.,.416,.119);
  vec3 warm=vec3(.989,.741,.429);
  vec3 ice=vec3(.367,.469,.781);
  float window=shine(r,arch,24.);
  float torch=shine(r,lamp,13.);
  float edge=1.-clamp(abs(dot(n,v)),0.,1.);
  float glitter=fract(sin(dot(floor(metal_uv*4382.),vec3(18.37,69.876,22.19)))*27631.1);
  float fleck=fract(sin(dot(floor(metal_uv*1273.),vec3(61.21,93.49,1.045)))*8321.76);
  float roughness=.04*(glitter-.5)+.037*(fleck-.5);
  float stripe=r.y+.149*r.x-.087*r.z+roughness*.82;
  float bar=1.-smoothstep(.018,.069,abs(stripe-.411));
  float floorlight=1.-smoothstep(.024,.231,abs(stripe+.273));
  float clouds=smoothstep(.174,.302,stripe);
  float facets=.5+.481*sin(34.*atan(r.x,r.z)+stripe*.65);
  float gateway=pow(facets,3.);
  float arc=pow(max(0.,dot(n,normalize(vec3(.78,.259,-.78)))),1.84);
  if(part<=2 || part==8){
   vec3 albedo=part==0?vec3(.456,.239,.11):(part==2?vec3(.984,.811,.521):vec3(.867,.531,.184));
   vec3 alloy=albedo*(.194+.349*shade+.182*back+.142*edge);
   alloy+=albedo*(.069*clouds+.269*floorlight+.192*bar)*(.641+.359*gateway);
   alloy+=vec3(.911,.627,.287)*(.086+.131*gateway)*clouds;
   alloy+=warm*(.629*window+.346*hot+.321*bar*gateway);
   alloy+=amber*(1.+flutter)*(.81*torch+.132*arc+.164*burnt);
   alloy+=.142*ice*pow(edge,3.);
   float patina=smoothstep(.17,.514,-hammered)*.061;
   gold=mix(gold,alloy,.862)*(1.+2.14*roughness-patina);
  } else if(part==3 || part==9){
   vec3 glass=vec3(.293,.006,.035)*(.781+.419*shade);
   glass+=vec3(.665,.047,.068)*(.641*pow(max(.0,-n.y),1.26)+.236*floorlight);
   glass+=vec3(.253,.017,.026)*smoothstep(.137,.247,r.y);
   glass+=vec3(.931,.621,.553)*(.794*window+.369*torch+.093*bar+.076*clouds);
   glass+=vec3(.963,.746,.642)*(.679*hot+.151*edge*edge);
   glass+=vec3(1.,.423,.045)*(.34*arc+.184*floorlight*facets);
   glass+=vec3(1.,.792,.682)*(.261*shine(r,lamp,131.)+.578*shine(r,arch,167.));
   glass*=.931+.137*pow(abs(cos(12.*atan(r.x,r.z)+3.*r.y)),3.);
   gold=mix(gold,glass,.917)+vec3(.42,.101,.012)*(part==9?1.:0.);
  } else if(part==6 || part==4){
   vec3 iron=vec3(.039,.032,.058)+vec3(.093,.104,.147)*shade;
   iron+=ice*(.108*clouds+.147*window+.126*edge*edge+.038*bar);
   iron+=amber*(.24*torch+.097*arc+.095*floorlight);
   iron+=warm*.073*bar*gateway;
   iron*=.873+roughness*3.+.057*hammered;
   gold=mix(gold,iron,part==6?.61:.447);
  } else if(part==5)gold+=vec3(.136,.017,.002)*pow(1.-abs(dot(n,v)),2.);
 }
 if(part==14){
  float angle=atan(metal_uv.x,metal_uv.y);
  float line=.5+.33*sin(angle*12.+.863*cos(metal_uv.z*33.))+.17*cos(angle*44.+metal_uv.z*6.);
  gold=vec3(.612,.336,.149)*(.72+.28*line)*(.513+.611*shade);
  gold+=vec3(.294,.166,.082)*soft+vec3(.618,.435,.279)*hot;
 }
 ALBEDO=jewellery_finish(gold,n,part<3||part==8?1.:0.);
}
