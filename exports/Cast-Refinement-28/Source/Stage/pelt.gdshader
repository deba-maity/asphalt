shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform vec3 dye:source_color=vec3(.35,.135,.063);
uniform float silver;
uniform bool locks=false;
float h(float x){return fract(sin(x*1.733)*77891.344);}
float lock(float x){
 float f=fract(x);
 float b=mix(h(floor(x)),h(floor(x)+1.),smoothstep(.18,.85,f));
 return mix(b,.5,smoothstep(.46,1.06,fwidth(x)));
}
void fragment(){
 vec3 n=normalize(NORMAL);
 vec3 v=normalize(VIEW);
 vec3 key=normalize(vec3(.83,.755,.629));
 vec3 back=normalize(vec3(-.867,.513,-.713));
 float u=UV.x*6.283185;
 float y=UV.y;
 float flow=u+.073*sin(29.*y+1.45*sin(2.*u))+.053*sin(23.*y-3.*u);
 float stripe=lock(11.93662*flow)+.37*lock(34.37747*flow);
 float fine=lock(45.041*flow+.6*sin(16.*u+21.*y));
 float stubble=lock(u*35.332+7.*sin(y*13.22)+4.1*y);
 float hair=(stripe-.685)*.052+(fine-.5)*.087+(stubble-.5)*.118;
 // The eldest vanaras retain brown guard hairs among their silver coat.
 // Carry this colour down the shaft toward the dark terminal brush.
 float frost=smoothstep(.62,.91,silver);
 float tip=smoothstep(.755-.269*frost,.979,y+.013*frost*sin(flow*3.));
 float top=.47+.5*dot(n,key);
 float rim=pow(max(0.,1.-abs(dot(n,v))),2.13);
 vec3 base=mix(dye,vec3(.68,.607,.53),.86*silver);
 base*=1.-frost*(.357+.081*stripe);
 vec3 fur=mix(base,vec3(.078,.049,.055),tip*(.88-.24*frost));
 vec3 sheen=vec3(.737,.56,.439)*pow(max(.0,dot(n,normalize(v+key))),12.);
 fur=fur*(.327+.697*top+hair*2.)+vec3(.031,.019,.024)+hair*.41;
 fur+=sheen*(.118+.051*fine)+vec3(1.,.593,.274)*pow(max(.0,dot(n,back)),2.)*(.35+.21*stripe);
 fur+=vec3(.072,.073,.094)*rim;
 if(locks){
  vec3 curl=COLOR.rgb;
  fur*=mix(vec3(.868,.826,.782),vec3(1.139,1.064,1.099),clamp(curl*1.29,vec3(0.),vec3(1.)));
  fur+=vec3(.094,.067,.047)*(rim+fine*.31);
 }
 ALBEDO=max(vec3(.009),fur);
}
