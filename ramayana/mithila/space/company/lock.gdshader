shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 russet:source_color=vec3(.0);
uniform float silver=0.;
// The ordinate identifies a fitted bystander. Zero leaves all other hair alone.
uniform vec2 market_style=vec2(.0);
#include "res://mithila/space/company/withers.gdshaderinc"
uniform bool mane=false;
uniform vec3 earth=vec3(.08,.049,.03);
varying vec3 position;
varying vec3 world;
varying vec3 grain_axis;
void vertex(){
 if(market_style.y>.0){
   float sweep=market_style.x;
   if(market_style.y<1.5){
     float crown=smoothstep(.095,.187,VERTEX.y);
     float coil=(1.-smoothstep(-.09,-.038,VERTEX.z))*(1.-smoothstep(.04,.095,VERTEX.y));
     VERTEX.x+=crown*(.006*sweep+.049*VERTEX.x)+coil*(.012*sweep-.09*VERTEX.x);
     VERTEX.y+=crown*(.009+.008*sweep-.063*VERTEX.x*sweep);
     VERTEX.y+=coil*(.014*sweep-.088*VERTEX.y);
   }else if(market_style.y>2.5){
     float beard=smoothstep(.044,.088,VERTEX.z)*(1.-smoothstep(-.032,.032,VERTEX.y));
     VERTEX.y-=beard*(.021+.018*sweep);
     VERTEX.x*=1.+beard*.15*sweep;
   }
 }
 vec3 m=vec3(UV2,1.-abs(UV2.x)-abs(UV2.y));
 if(m.z<0.)m.xy=(1.-abs(m.yx))*sign(m.xy);
 if(mane){
   vec3 origin=VERTEX;
   bend_neck(origin,m,true);
   bend_neck(VERTEX,NORMAL,true);
 }
 grain_axis=normalize(mat3(MODEL_MATRIX)*m);
 position=VERTEX;world=(MODEL_MATRIX*vec4(position,1.)).xyz;}
float hash(float x){return fract(sin(x*1.1933)*682.337);}
void fragment(){
 vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
 vec3 v=normalize(CAMERA_POSITION_WORLD-world);
 vec3 key=normalize(vec3(-.81,.56,.62));
 float fibre=UV.y>5.5?7.:(UV.y>3.5?29.:134.);
 float y=fract(UV.y*.5);
 float u=UV.x*fibre+.52*sin(14.*y+UV.x*6.28)+.161*sin(36.*y+UV.x*13.);
 float thread=mix(hash(floor(u)),hash(1.+floor(u)),smoothstep(.23,.67,fract(u)));
 thread=mix(thread,.424,smoothstep(.47,2.04,fwidth(u)));
 vec3 flow=normalize(grain_axis);
 float softness=clamp(.46+.5*dot(n,key),0.,1.);
 float glint=dot(flow,normalize(key+v));
 float veil=exp(-pow(abs(glint+.12*thread)*3.84,2.));
 float anisotropic=veil*(.3+.7*softness)*(.35+1.04*thread);
 float beard=smoothstep(.031,.073,position.z);
 float edge=pow(max(.0,1.-abs(dot(n,v))),1.31);
 float rim=pow(max(.0,dot(n,normalize(vec3(.88,.24,-.54)))),2.);
 vec3 fill=mix(vec3(.057,.039,.038),vec3(.123,.067,.04),thread)*(.386+.695*softness);
 vec3 shape=earth*.177+fill+vec3(.156,.142,.154)*anisotropic;
 shape+=vec3(.201,.104,.066)*rim*(.289+.78*thread)*(1.-beard*.564);
 shape+=vec3(.162,.174,.221)*edge*max(.0,-n.x)*(.173+.73*thread);
 shape*=.885;
 shape+=vec3(.54,.526,.515)*silver*silver*(.12+.89*thread)*(.41+.72*softness);
 float line=fract(sin(floor(UV.x*93.+3.*sin(UV.y*4.)))*669.8);
 shape+=(.037+.092*silver*silver)*vec3(1.,.93,.91)*(line-.37)*(.6+.4*softness);
 shape+=vec3(.072,.068,.055)*pow(max(.0,dot(n,key)),19.)*(.38+.62*thread);
 if(russet.r>.01){
  float dark=max(.0,.19-length(earth));
  shape+=russet*(.126+.19*thread+.105*softness)*(1.-dark*3.)*(1.-silver);
  shape+=russet*rim*(.37*thread+.16);
 }
 if(market_style.y>.0){
  // Low, warm reflection along the combed ridges. Fade individual fibres
  // into the mass of the hair when a lock is smaller than a pixel.
  float clear=1.-smoothstep(.26,1.04,fwidth(UV.x)*88.);
  float glint2=dot(flow,normalize(v+vec3(.47,.75,-.23)));
  float sheen=exp2(-35.*glint2*glint2)*smoothstep(-.44,.94,n.y);
  shape+=vec3(.141,.123,.12)*sheen*(.57+.74*thread);
  shape+=(1.-silver)*vec3(.091,.069,.044)*(line-.41)*clear;
  shape+=vec3(.23,.24,.251)*silver*silver*(.52+.59*softness);
 }
 ALBEDO=shape*mix(vec3(1.),vec3(.978,.818,.699),beard)+vec3(.011,.006,.005);
}
