shader_type spatial;
render_mode cull_disabled, unshaded, fog_disabled;
uniform vec3 colour:source_color;
uniform vec3 lining:source_color;
uniform float richness=.6;
uniform float variety=1.;
uniform int cut=0;
uniform bool dusk=false;
uniform bool scar=false;
uniform bool shawl=false;
varying vec3 axis;
varying vec3 rest;
void vertex(){
 if(shawl){
  // Let the veil fall outside the sleeve, with the hem and gold edging
  // following the same folds. The brow line stays fitted to the head.
  float mantle=1.-smoothstep(1.48,1.67,VERTEX.y);
  float outer=smoothstep(.127,.212,abs(VERTEX.x));
  float hem=1.-smoothstep(1.268,1.468,VERTEX.y);
  float drape=mantle*outer;
  float pleat=sin(82.*VERTEX.z+VERTEX.y*4.3);
  VERTEX.x+=sign(VERTEX.x)*drape*(.079+.009*pleat-.026*hem);
  VERTEX.y-=hem*(.057-.017*pleat);
  VERTEX.z+=drape*(.021+.012*cos(54.*VERTEX.x));
 }
 rest=VERTEX;
 axis=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float square(float x){return x*x;}
float stripe(float d,float c,float w){
 float aa=min(.14,.69*fwidth(d)+.0001);
 return 1.-smoothstep(w-aa,w+aa,abs(d-c));
}
float petals(vec2 coord){
 float scale=max(fwidth(coord.x),fwidth(coord.y));
 if(scale>.44)return .042;
 vec2 q=fract(coord)-.5;
 float a=atan(q.y,q.x);
 float r=length(q);
 float freq=4.+mod(variety,4.);
 float center=step(r,.054);
 float edge=1.-smoothstep(.095,.146,r);
 float outer=.034+.195*pow(.51+.485*cos(a*freq),.64);
 float petal=stripe(r,outer,.024);
 float radial=(1.-smoothstep(.00,.035,abs(sin(a*freq*.5))*.2))*smoothstep(.1,.21,r)*(1.-smoothstep(.21,.258,r));
 float outerdot=1.-smoothstep(.008,.03,abs(r-.289)+abs(cos(a*freq*.5))*.119);
 return mix(min(1.,petal+edge*.34+center+.64*radial+outerdot*.87),.041,smoothstep(.064,.386,scale));
}
void fragment(){
 vec2 p=UV;
 float across=p.x;
 float down=p.y;
 float warp=1.;
 float weft=8.;
 float shadow=1.;
 float edge=1.;
 float scale=1.;
 vec3 dye=colour;
 if(cut==1){
  // The lower pleats and shoulder pleats occupy separate charts.
  if(p.y>=.651){
   across=(p.y-.656)*2.923;
   down=p.x;
   weft=8.3;
   edge=min(across,1.-across);
  }else{
   across=p.x;
   down=p.y*.98;
   weft=1.17;
   edge=(p.y-.009)*3.9;
   warp=5.61;
  }
 }else if(cut==2){
  if(p.y<0.)p.y=abs(p.y);
  across=p.x;
  down=p.y;
  warp=1.8;
  weft=1.11;
 }else if(cut==3){
  across=p.y;
  down=p.x;
  weft=3.01;
  edge=min(across,1.-across);
 }else if(cut==4){
  across=p.x;
  down=p.y;
  weft=8.54;
  edge=min(across,1.-across);
 }else if(cut==5){
  across=p.x;
  down=p.y;
  warp=2.9;
  weft=1.;
  edge=min(p.y,1.-p.y)*1.64;
 }else{
  across=p.x;
  down=p.y;
  warp=1.59;
  weft=1.;
  edge=min(abs(across),abs(1.-across))*1.441;
 }
 if(cut==0)edge=1.;
 vec2 tex=vec2(across*warp,down*weft);
 vec2 tile=tex*(2.53+1.41*richness);
 tile.x+=.50*mod(floor(tile.y),2.);
 float mot=petals(tile);
 float d=abs(edge);
 float seam=stripe(d,.017,.009)+stripe(d,.109,.006)+stripe(d,.134,.0029);
 float wave=stripe(d,.063+.026*sin(down*weft*68.),.006);
 float cross=stripe(d,.063-.026*sin(down*weft*68.),.004);
 float panel=(1.-smoothstep(.105,.111,d))*smoothstep(.019,.026,d);
 float dotwork=stripe(d,.063,.014)*(1.-smoothstep(.13,.43,abs(sin(down*weft*68.))));
 float gilt=clamp(seam+panel*(wave+cross+dotwork+.31)+mot*(.43+.55*richness),0.,1.);
 gilt*=mix(.22,1.,richness);
 dye=mix(dye,lining,panel*.51);
 float fibre_dx=clamp(1.-fwidth(tex.x)*129.,0.,1.);
 float fibre_dy=clamp(1.-fwidth(tex.y)*128.,0.,1.);
 float hair=sin(1102.*tex.x+sin(173.*tex.y))*.044*fibre_dx+sin(1298.*tex.y)*.044*fibre_dy;
 float grain=fract(52.982*fract(dot(floor(tex*702.),vec2(.06711,.00583))));
 vec3 n=normalize(NORMAL);
 vec3 eye=normalize(VIEW);
 float key=max(.0,dot(n,normalize(vec3(.68,.766,.732))));
 float wrap=.51+.46*dot(n,normalize(vec3(-.85,.3,.31)));
 float side=max(.0,dot(n,normalize(vec3(-.811,.68,-.82))));
 float rim=pow(clamp(1.-abs(dot(n,eye)),.0,1.),2.7);
 float grad=.72+.29*smoothstep(.46,1.49,axis.y);
 float sheen=pow(clamp(dot(n,normalize(vec3(.62,.86,1.64))),0.,1.),12.);
 float flare=pow(clamp(dot(n,normalize(vec3(.856,.57,.745))),0.,1.),28.);
 float thread=.5+.5*sin(tex.x*248.+sin(211.*tex.y));
 vec3 fill=(dusk?vec3(.31,.227,.286):vec3(.34,.36,.43))+.27*wrap;
 vec3 light=(dusk?vec3(.986,.654,.467):vec3(1.08,.978,.864))*key;
 vec3 warm=dusk?vec3(1.,.378,.15):vec3(1.,.733,.438);
 vec3 silk=dye*(fill+light)*(.963+hair+.059*(grain-.5));
 silk+=warm*(.09*sheen+.059*side)*(.41+.56*richness)+rim*vec3(.077,.067,.07);
 vec3 gold=mix(vec3(.59,.33,.115),vec3(1.,.757,.387),.46*key+.21*thread);
 gold=gold*(fill*.65+light*.737)+warm*(.35*sheen+.372*flare+.13*side);
 vec3 col=mix(silk,gold,gilt);
 col+=warm*rim*side*.336;
 if(scar)col*=1.-.18*grain;
 ALBEDO=max(vec3(0.),col*grad);
}
