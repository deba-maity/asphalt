shader_type spatial;
render_mode cull_disabled,unshaded,fog_disabled;
varying vec3 p;
uniform vec3 dye:source_color;
void vertex(){p=VERTEX;}
float hash(vec3 q){
 vec3 u=fract(q*vec3(.1031,.1022,.1103));
 u+=dot(u,u.yzx+31.11);
 return fract((u.y+u.z)*u.x);
}
float veins(vec3 q){
 vec3 i=floor(q);vec3 t=smoothstep(vec3(.0),vec3(1.),fract(q));
 vec3 v=vec3(1.,.0,.0);
 float a=mix(hash(i),hash(i+v),t.x);
 float b=mix(hash(i+v.zxy),hash(i+v+v.zxy),t.x);
 float c=mix(hash(i+v.yzx),hash(i+v+v.yzx),t.x);
 float d=mix(hash(i+v.zxy+v.yzx),hash(i+1.),t.x);
 return mix(mix(a,b,t.y),mix(c,d,t.y),t.z);
}
void fragment(){
 float grain=hash(floor(p*1203.));
 float high=veins(p*296.);
 float mid=veins(p*125.)+.48*high;
 float low=veins(p*37.+.479*mid);
 float speck=veins(p*77.+.422*mid);
 float fold=.13*low+.042*mid+.32*p.x+.141*p.z;
 float seam=1.-smoothstep(.0014,.011,abs(p.y-.24*fold-.035*low+.006*high));
 vec3 bed=mix(vec3(.237,.192,.179),dye*.772,.311+.56*low);
 bed*=.378+.422*low+.091*high+.289*mid+grain*.21;
 bed+=vec3(.096,.085,.062)*seam;
 bed+=vec3(.184,.173,.14)*smoothstep(.742,.961,speck);
 bed*=1.-.47*smoothstep(.781,.92,high);
 vec3 n=normalize(NORMAL+vec3(dFdx(mid),-dFdy(mid),.0)*.52);
 float side=max(.0,dot(n,normalize(vec3(.54,.76,.43))));
 float fill=max(.0,dot(n,normalize(vec3(-.74,.33,.62))));
 ALBEDO=bed*(vec3(.53,.53,.55)+vec3(1.,.894,.73)*side+.248*fill);
}
