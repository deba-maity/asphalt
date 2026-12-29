shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled, fog_disabled;
uniform sampler2D painting : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool textured=true;
uniform vec3 tint=vec3(1.);
uniform bool rock=false;
uniform bool leaf=false;
uniform bool floor_tile=false;
uniform bool barefoot=false;
uniform float avian_stance=0.;
uniform vec4 pads=vec4(0.);
uniform bool hooves=false;
uniform bool chital=false;
uniform bool night=false;
uniform bool gold=false;
uniform vec3 heel_a=vec3(0.);
uniform vec3 heel_b=vec3(0.);
uniform vec3 toe_a=vec3(0.);
uniform vec3 toe_b=vec3(0.);
varying vec3 world;
varying vec3 axis;

float hash(vec2 p){vec3 v=fract(p.xyx*.1031);v+=dot(v,v.yzx+33.33);return fract((v.x+v.y)*v.z);}
float noise(vec2 p) {
 vec2 a=floor(p);vec2 t=fract(p);t=t*t*(3.-2.*t);
 return mix(mix(hash(a),hash(a+vec2(1.,0.)),t.x),mix(hash(a+vec2(0.,1.)),hash(a+vec2(1.)),t.x),t.y);
}
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 axis=MODEL_NORMAL_MATRIX*NORMAL;
}
float footprint(vec2 p,vec2 a,vec2 b){
 vec2 line=b-a;
 vec2 point=p-a;
 vec2 q=point-line*clamp(dot(point,line)/max(.001,dot(line,line)),0.,1.);
 return dot(q,q);
}
// Resolve the weight under the heel, forefoot and great toe separately.
// The ball bone stops behind the toes. The inside of the arch stays light.
float sole_contact(vec2 p,vec2 ankle,vec2 ball,float side){
 vec2 step_axis=ball-ankle;
 float len=max(length(step_axis),.001);
 vec2 forward=step_axis/len;
 vec2 across=vec2(forward.y,-forward.x)*side;
 vec2 q=vec2(dot(p-ankle,across),dot(p-ankle,forward))*(.17125/len);
 float heel=footprint(q,vec2(.0,-.021),vec2(.003,.024));
 float outer=footprint(q,vec2(.018,.026),vec2(.028,.156));
 float fore=footprint(q,vec2(.009,.142),vec2(-.003,.205));
 float toe=footprint(q,vec2(.012,.207),vec2(-.021,.235));
 float weight=max(.79*exp(-924.*heel),.35*exp(-961.*outer));
 return max(weight,max(.73*exp(-516.*fore),.81*exp(-985.*toe)));
}
float deer_contact(vec2 p,vec3 hoof){
 vec2 v=(p-hoof.xz-vec2(.0,.012))*vec2(1.26,1.);
 float lift=max(.0,hoof.y-.047);
 float d=dot(v,v);
 return (.79*exp(-1150.*d)+.297*exp(-171.*d))*exp(-24.*lift);
}
float bird_contact(vec2 p,float side){
 vec2 q=p-vec2(.052*side,.007-.021*side);
 float d=footprint(q,vec2(0.,-.068),vec2(0.,.107));
 d=min(d,footprint(q,vec2(.0,.011),vec2(.042,.078)));
 d=min(d,footprint(q,vec2(.0,.011),vec2(-.042,.078)));
 return .71*exp(-d*4800.)+.27*exp(-d*471.);
}
void fragment(){
 vec3 n=normalize(axis);
 vec3 base=(textured?texture(painting,UV).rgb:vec3(1.))*tint*COLOR.rgb;
 if(leaf&&length(base)<.082)discard;
 float luma=dot(base,vec3(.26,.65,.09));
 base=mix(base,vec3(luma),.18);
 float height=world.y;
 vec2 at=world.xz+vec2(.473,-.519)*height;
 float pattern=.43*noise(at*.81)+.29*noise(at*2.22)+.17*noise(at*6.6)+.11*noise(at*15.5);
 float pool=1.-smoothstep(.3,2.4,length(at-vec2(.2,-.2)));
 float sun=smoothstep(.46,.646,pattern+pool*.146);
 if(leaf){
  base=base*vec3(.68,1.11,.83)+vec3(.038,.054,.047);
  sun=mix(sun,.75,.38);
 }
 float distant=1.-exp(-max(.0,distance(CAMERA_POSITION_WORLD,world)-2.)*.022);
 float cool=smoothstep(.0,.21,height);
 vec3 blue=night?vec3(.086,.111,.213):vec3(.317,.409,.512);
 vec3 warm=night?vec3(.97,.29,.12):vec3(1.07,.885,.566);
 if(rock)base*=vec3(.803,.88,1.09);
 if(floor_tile){
  float d=min(footprint(world.xz,heel_a.xz,toe_a.xz),footprint(world.xz,heel_b.xz,toe_b.xz));
  float penumbra=exp(-dot(world.xz,world.xz)*2.6);
  float dark=.49*exp(-d*19.)+.47*exp(-d*275.)+.18*penumbra;
  if(barefoot){
   float shade=max(sole_contact(world.xz,heel_a.xz,toe_a.xz,1.),
                   sole_contact(world.xz,heel_b.xz,toe_b.xz,-1.));
   dark=.14*penumbra+.281*exp(-d*24.)+shade;
   distant*=1.-smoothstep(.01,.65,shade);
  }
  if(hooves){
   vec2 point=world.xz*vec2(1.2,1.);
   float hoof=min(min(distance(point,heel_a.xz*vec2(1.2,1.)),distance(point,heel_b.xz*vec2(1.2,1.))),
                  min(distance(point,toe_a.xz*vec2(1.2,1.)),distance(point,toe_b.xz*vec2(1.2,1.))));
   float belt=max(.0,hoof-.068);
   dark=.28*exp(-dot(point,point))+.36*exp(-14.*belt)+.653*exp(-belt*belt*1250.);
  }
  if(chital){
   dark=.256*exp(-2.16*dot(world.xz,world.xz))+
       max(max(deer_contact(world.xz,heel_a),deer_contact(world.xz,heel_b)),
           max(deer_contact(world.xz,toe_a),deer_contact(world.xz,toe_b)));
  }
  if(pads.w>.0){
   vec2 f=vec2(abs(world.x)-pads.x,min(abs(world.z-pads.y),abs(world.z-pads.z)));
   float outside=max(.0,length(f)-pads.w*.832)/pads.w;
   float belly=dot(world.xz*vec2(1.38,.61),world.xz*vec2(1.38,.61));
   dark=.693*exp(-outside*outside*4.83)+.323*exp(-outside*1.27)+.294*exp(-belly);
  }
  if(avian_stance>0.){
   float smudge=exp(-dot(world.xz,world.xz)*18.);
   dark=.15*smudge+max(bird_contact(world.xz,1.),bird_contact(world.xz,-1.));
   sun=mix(sun,.73,smudge);
  }
  base*=1.-min(.937,dark);
  base*=vec3(.903,.83,.78);
 }
 float skylight=.71+.27*max(n.y,.0)+.24*max(n.z,.0);
 float rim=pow(max(.0,1.-abs(dot(n,normalize(CAMERA_POSITION_WORLD-world)))),3.);
 vec3 ambient=base*blue*skylight;
 if(night){
  float light=pow(.5+.5*cos(world.x*1.931+world.z*.284),7.);
  ambient+=light*warm*(.136+.46*base)*(.3+.7*rim);
 }
 if(gold)ambient+=warm*vec3(.27,.207,.092)*sun;
 vec3 haze=night?vec3(.051,.083,.146):vec3(.336,.425,.483);
 EMISSION=mix(ambient,haze,distant);
 ALBEDO=base*(1.-distant)*(.13+sun*.89);
 ROUGHNESS=.89;

}
void light(){
 float lit=smoothstep(-.46,.94,dot(NORMAL,LIGHT));
 DIFFUSE_LIGHT+=ALBEDO*ATTENUATION*LIGHT_COLOR*lit*.307;
}
