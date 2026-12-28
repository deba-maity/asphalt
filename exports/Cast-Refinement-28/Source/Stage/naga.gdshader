shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform vec3 dye:source_color;
uniform int part;

varying vec3 q;
varying vec3 pigment;
varying vec3 normal;
void vertex(){
 q=VERTEX;
 normal=NORMAL;
 pigment=OUTPUT_IS_SRGB?pow(max(COLOR.rgb,vec3(.0001)),vec3(.454545)):COLOR.rgb;
}
float grain(vec3 p){
 vec3 a=fract(p*vec3(.1031,.1067,.1177));
 a+=dot(a,a.zyx+31.141);
 return fract((a.x+a.y)*a.z);
}
float noise3(vec3 p){
 vec3 a=floor(p);
 vec3 f=smoothstep(vec3(.0),vec3(1.),fract(p));
 vec3 h=vec3(1.,0.,0.);
 return mix(mix(mix(grain(a),grain(a+h),f.x),mix(grain(a+h.yxy),grain(a+h.xxy),f.x),f.y),
 mix(mix(grain(a+h.yyx),grain(a+h.xyx),f.x),mix(grain(a+h.yxx),grain(a+1.),f.x),f.y),f.z);
}


vec3 tile(vec2 grid){
 float row=floor(grid.y);
 float best=10.;
 vec3 hit=vec3(0.);
 for(int i=-1;i<=1;i++){
  float y=row+float(i);
  float x=grid.x+mod(y,2.)*.5;
  vec2 a=vec2(fract(x)-.5,(grid.y-y-.5)*.612);
  float d=dot(a,a)+.183*abs(a.y);
  if(d<best){
   best=d;
   hit=vec3(a,grain(vec3(floor(x),y,.53)));
  }
 }
 return hit;
}
void fragment(){
 vec2 grid=UV;
 float cloud=noise3(q*28.);
 float grain5=noise3(q*87.);
 float grit=noise3(q*671.);
 vec3 cell=tile(grid+.1*cloud+.034*grain5);
 float d=length(cell.xy*vec2(.94,1.13))+.05*abs(cell.y);
 float aa=1.-smoothstep(.24,1.,length(fwidth(grid)));
 float rim=smoothstep(.394,.49,d);
 float luster=.61+.44*cell.z+.244*grain5+.063*grit;
 vec3 c=dye;
 float relief=0.;
 if(part==0||part==1){
  float bands=cos(grid.y*.479+.754*cos(grid.x*.852)+cloud*2.1+.681*grain5);
  float spots=smoothstep(.3,.56,bands);
  float border=smoothstep(.3,.74,bands);
  c*=1.27+.96*cloud;
  float hood=smoothstep(317.,359.,grid.y);
  c=mix(c,vec3(.511,.277,.062)*(.819+.776*cloud),spots*.72*(1.-hood));
  c*=1.-border*.49*(1.-hood);
  if(part==1&&grid.y>317.){
   float axial=abs(grid.x-25.5);
   float plate=(1.-smoothstep(2.7,3.2,axial+.52*(cloud-.5)))*hood;
   float band=cos((grid.y+.138*axial*axial)*4.167);
   float groove=1.-smoothstep(-1.,-.43,band);
   c=mix(c,vec3(.585,.362,.137)*(.61+.63*cloud)*(.951-.57*groove),plate);
   relief-=plate*.51*groove;
   rim*=1.-plate;
   c=mix(c,vec3(.734,.501,.216),.65*hood*smoothstep(5.,6.7,axial));
  }
 }else{
  c*=.527+cloud*1.192;
  if(part==2)c=mix(c,vec3(.691,.467,.232),.74*(1.-smoothstep(-.016,-.003,q.y))+.272*step(.918,cell.z));
  c*=1.-.723*smoothstep(.756,.904,grain5);
 }
 float keel=(1.-smoothstep(.025,.161,abs(cell.x)));
 relief+=(.654-d+.083*keel-.16*rim)*aa+.039*grit;
 c*=mix(.826,luster*(1.-rim*.681)+keel*.129,aa);
 ALBEDO=clamp(c,vec3(.003),vec3(1.));
 METALLIC=.146;
 ROUGHNESS=.317+.132*grain5-.127*keel;
 NORMAL=normalize(NORMAL+vec3(dFdx(relief),dFdy(relief),0.)*1.117);
}