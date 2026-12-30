shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform vec3 tint:source_color;
uniform bool dark_scene;
uniform bool antique;
uniform bool battle;
uniform float wear;
uniform bool satin;
uniform bool bone;
uniform bool gold;
#include "res://mithila/space/company/filigree.gdshaderinc"
varying vec3 pos;
void vertex(){pos=VERTEX;}
float spark(vec3 n,vec3 k,float p){return pow(clamp(dot(n,normalize(k)),.00001,1.),p);}
float rough(vec2 v){
 vec3 p=fract(vec3(v.xyx)*vec3(.1031,.1030,.0973));
 p+=dot(p,p.yzx+33.33);
 return fract((p.x+p.y)*p.z);
}
void fragment(){
 vec3 n=normalize(NORMAL);
 vec3 v=normalize(VIEW);
 if(dot(n,v)<0.)n=-n;
 vec2 tex=pos.xy+.718*pos.z;
 float d=rough(floor(tex*2123.));
 float m=.54*rough(floor(tex*193.))+.31*rough(floor(tex*379.))+.15*d;
 float grain=(d-.5)*.07+(m-.5)*.094;
 float line=sin(pos.x*632.+sin(91.*pos.y)*15.+74.*pos.z);
 float striation=smoothstep(.941,.9996,line)*(.35+.65*d);
 vec3 r=reflect(-v,n);
 vec3 high=normalize(vec3(.612,.61,.552));
 vec3 ember=normalize(vec3(-.791,.45,-.71));
 vec3 blue=normalize(vec3(-.725,.24,.515));
 float spec=spark(r,high,42.);
 float fire=spark(r,ember,27.);
 float glow=spark(r,blue,9.);
 float key=.523+.467*dot(n,high);
 float side=.467+.51*dot(n,blue);
 float back=spark(n,ember,1.82);
 float edge=pow(1.-clamp(dot(v,n),.0,1.),2.);
 float height=r.y-.16*r.x+.12*r.z+.128*grain;
 float sky=smoothstep(.14,.27,height);
 float wall=smoothstep(-.67,-.21,height)*(1.-smoothstep(-.19,.07,height));
 float spot=pow(max(0.,1.-abs(height+.236)),16.);
 vec3 warm=dark_scene?vec3(.941,.339,.118):vec3(.94,.649,.35);
 vec3 sun=dark_scene?vec3(1.,.762,.59):vec3(.995,.875,.712);
 vec3 cool=vec3(.442,.611,.857);
 vec3 base=tint*(.556+.531*key+.137*side);
 vec3 fill=mix(vec3(.06,.047,.055),vec3(.022,.028,.056),sky);
 vec3 hue=gold?vec3(.923,.541,.215):vec3(.462,.588,.745);
 vec3 light=tint*(.43+.344*key+.266*side);
 vec3 mirror=base*1.31+wall*warm*.084+sky*hue*.149+spot*sun*.102;
 vec3 c=mix(light,mirror,.893);
 c+=hue*(.378*glow+.185*edge*side);
 c+=sun*(.714*spec+.29*spark(r,high,10.))+warm*(.81*fire+.216*back);
 c*=.928+grain+.021*line;
 c+=striation*.021*sun+.038*fill;
 if(satin)c=base*(.782+grain)+.13*spec*sun+warm*(back*.221+edge*.058)+cool*.029*side;
 if(bone)c=base*(.803+grain)+sun*(.13*spec+.18*key)+warm*.25*back;
 c*=.94+.102*smoothstep(-.19,.62,pos.y);
 if(!satin && !bone){
  vec3 field=pow(max(tint,vec3(.001)),vec3(1.84));
  vec3 deep=field*(.48+.604*key+.36*side)+vec3(.019,.019,.027);
  vec3 gleam=sky*cool*.105+wall*warm*.063+spot*sun*.053+glow*cool*.235;
  vec3 outcol=deep*(.928+grain+.034*line)+gleam*(.68+.41*d);
  outcol+=warm*(.593*fire+.187*back)+sun*(.462*spec+.148*spark(r,high,9.8))+edge*cool*.106;
  c=outcol+striation*.019*hue;
  if(gold){
   float window=smoothstep(.11,.158,height+.028*grain)*(1.-smoothstep(.37,.43,height));
   float firelight=exp(-abs(height+.17)*8.7);
   float edge_light=exp(-pow(abs(height-.74)*13.,2.));
   float gate=pow(.5+.496*cos(5.4*atan(r.x,r.z)+.131*r.y),2.);
   vec3 alloy=pow(max(tint,vec3(.002)),vec3(1.189))*(.184+.278*key+.176*side);
   vec3 specular=tint*(.235*sky+.357*window+.119*wall+.431*firelight+.14*edge_light)*(.49+.53*gate);
   vec3 sparkle=sun*(.91*spec+.146*spark(r,high,8.)+.276*edge_light*gate)+warm*.86*fire;
   vec3 shadow=vec3(.074,.033,.019)+(.1*glow+.238*back)*hue;
   vec3 strip=vec3(.43,.326,.172)*spot*(.42+.52*gate);
   c=(alloy+specular+sparkle+edge*hue*.128+shadow+strip)*(.999+grain+.022*line);
   c+=.032*sun*striation;
   if(antique){
    vec2 impl=vec2(pos.x*284.+pos.z*147.,pos.y*351.-pos.x*76.);
    float groove=smoothstep(.81,.981,abs(sin(impl.x)*sin(impl.y)));
    float bead=smoothstep(.78,.9,sin(impl.x*.61+.1)*cos(impl.y*1.74));
    float cut=.34*groove+.176*bead;
    vec3 shade=vec3(.477,.312,.213)*(.631+.257*m);
    c*=mix(vec3(.887,.796,.731),vec3(1.077,.983,.922),key*.643+firelight*.331);
    c=mix(c,shade*c,cut*(.83+.26*m));
    c+=vec3(1.,.813,.526)*(.103*window+.137*spec+.054*fire)*(.689+.51*d);
    c+=vec3(.112,.079,.058)*striation;
   }
  }
 }else c*=.814;
 if(battle && !bone) {
  // Broken scratches and darker tarnish. Fade strokes narrower than a pixel.
  vec2 bent=vec2(.71*tex.x-.704*tex.y,.704*tex.x+.71*tex.y);
  float chip=0.;
  float rim=0.;
  for(int i=0;i<3;i++) {
   bent=vec2(.551*bent.x+.835*bent.y,.551*bent.y-.835*bent.x);
   vec2 q=bent*vec2(24.,115.)+wear;
   float seed=rough(floor(q));
   vec2 local=fract(q)-vec2(.5);
   float cut=(local.y+(.23*seed-.117)*local.x+.016*sin(q.x*19.))/.041;
   float weight=smoothstep(.842,.989,seed)*(1.-smoothstep(.26,.5,abs(local.x)));
   chip+=weight*exp(-cut*cut);
   rim+=weight*exp(-(cut+1.66)*(cut+1.66));
  }
  vec2 field=tex*74.;
  float tarnish=rough(floor(field))*.28+m*.72;
  float aa=1.-smoothstep(.0034,.012,length(fwidth(tex)));
  c*=1.-wear*(.09+.148*(1.-tarnish)+.413*chip*aa);
  c+=mix(cool,sun,.68)*wear*aa*rim*(.119+.237*key);
  c+=warm*.097*back+sun*.179*spec;
 }
 ALBEDO=jewellery_finish(c,n,gold?1.:0.);
}
