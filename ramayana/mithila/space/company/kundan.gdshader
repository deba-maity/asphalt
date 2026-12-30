shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform vec3 tint:source_color;
uniform int jewel;
varying vec3 local_point;
void vertex(){local_point=VERTEX;}
float grit(vec3 v){
 vec3 a=fract(v*vec3(.1031,.1067,.1177));
 a+=dot(a,a.zyx+31.141);
 return fract((a.x+a.y)*a.z);
}
void fragment(){
 vec3 v=normalize(VIEW);
 vec3 n=normalize(NORMAL);
 if(dot(n,v)<0.)n=-n;
 vec3 r=reflect(-v,n);
 vec3 light=normalize(vec3(.72,.671,.592));
 float hot=pow(max(.0,dot(r,light)),56.);
 float cold=pow(max(.0,dot(r,normalize(vec3(-.865,.301,-.31)))),12.);
 float softness=.5+.5*dot(n,light);
 float rim=pow(1.-max(.0,dot(n,v)),2.6);
 vec3 p=local_point;
 float chip=grit(floor(p*2327.));
 float salt=grit(floor(p*731.));
 vec3 c=vec3(.0);
 if(jewel==3){
  float knot=sin(p.y*1771.+7.31*sin(p.x*451.));
  float cut=.5+.5*cos(dot(p,vec3(2261.,-576.,2241.))+2.431*knot+2.91*salt);
  c=mix(vec3(.061,.018,.016),vec3(.442,.139,.049),.9*softness);
  c*=.482+.236*chip+.368*cut+.131*salt;
  c+=vec3(.121,.068,.043)*hot+vec3(.214,.091,.034)*cold;
 }else if(jewel==2){
  c=mix(vec3(.541,.371,.231),vec3(.996,.918,.806),softness);
  c+=vec3(.092,.116,.143)*rim+.221*hot+.168*cold;
  c*=.94+.112*chip;
 }else{
  float up=max(0.,r.y);
  float window=smoothstep(.097,.187,up)*(1.-smoothstep(.27,.39,up));
  float lightbox=(1.-smoothstep(.65,.96,length((r.xy-vec2(.33,.62))*vec2(2.8,6.))))*smoothstep(-.07,.31,r.z);
  float facet=cos(10.*atan(n.x,n.y)+2.1*r.z+.17*salt)*smoothstep(.0,.432,length(n.xy));
  float caustic=pow(max(.0,dot(r,normalize(vec3(-.171,-.794,.561)))),3.61);
  vec3 shade=mix(vec3(.031,.016,.026),tint*(.491+.381*softness)+vec3(.019,.008,.013),.711+.082*facet+.139*up);
  c=shade+tint*(.156*window+.063*pow(max(0.,facet),9.)+.361*caustic);
  c*=.934+.091*chip+.034*salt;
  c+=vec3(1.,.884,.733)*(.973*hot+.456*lightbox+.081*window);
  c+=vec3(.432,.514,.813)*(.771*cold+.278*rim);
  c+=vec3(1.,.643,.32)*caustic*.165;
 }
 ALBEDO=max(c,vec3(.0));
}
