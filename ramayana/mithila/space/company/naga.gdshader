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
 float snout=part==2?smoothstep(.181,.217,q.z):.0;
 if(snout>.0){
  cell=tile(vec2(q.x*62.,(q.y-.316*q.z)*78.)+.019*cloud+.079*grain5);
  d=mix(d,length(cell.xy*vec2(.964,1.061)),snout);
  rim=mix(rim,smoothstep(.348,.451,d),snout);
  aa=mix(aa,.94,snout);
 }
 float luster=.61+.44*cell.z+.244*grain5+.063*grit;
 vec3 c=dye;
 float relief=0.;
 if(part==0||part==1){
  float bands=cos(grid.y*.521+.764*cos(grid.x*TAU*4./34.)+cloud*1.71+.246*grain5);
  float spots=smoothstep(.3,.56,bands);
  float border=smoothstep(.3,.74,bands);
  c*=1.048+.796*cloud;
  c*=vec3(1.043,.917,1.098);
  float hood=smoothstep(317.,359.,grid.y);
  c=mix(c,vec3(.276,.169,.092)*(.827+.624*cloud),spots*.756*(1.-hood));
  c*=1.-border*.561*(1.-hood);
  c=mix(c,vec3(.622,.446,.211),.381*exp(-93.*pow(abs(bands-.282),2.))*(1.-hood));
  if(part==1&&grid.y>317.){
   float axial=abs(grid.x-25.5);
   float plate=(1.-smoothstep(2.7,3.2,axial+.52*(cloud-.5)))*hood;
   float band=cos((grid.y+.138*axial*axial)*4.167);
   float groove=1.-smoothstep(-1.,-.43,band);
   c=mix(c,vec3(.585,.362,.137)*(.61+.63*cloud)*(.951-.57*groove),plate);
   relief-=plate*.51*groove;
   rim*=1.-plate;
   float rear=min(axial,34.-axial);
   c=mix(c,vec3(.643,.467,.216),.47*hood*smoothstep(6.,7.6,rear));
   vec2 spot_uv=vec2((rear-5.3)*.61,(grid.y-370.)*.216);
   float spot=length(spot_uv);
   c=mix(c,vec3(.035,.027,.022),.78*(1.-smoothstep(.86,1.14,spot)));
   c+=vec3(.26,.132,.081)*.631*exp(-36.*pow(abs(spot-1.19),2.));
  }
 }else{
  c*=.489+cloud*1.077;
  if(part==2)c=mix(c,vec3(.691,.467,.232),.638*(1.-smoothstep(-.016,-.003,q.y))+.163*step(.918,cell.z));
  c*=1.-.432*smoothstep(.793,.941,grain5);
  if(part==2){
   float band=exp(-pow(abs(q.y-.016+.038*(.122-q.z))/.012,2.));
   c*=1.-.634*band*(1.-smoothstep(.099,.163,q.z));
  }
 }
 float keel=(1.-smoothstep(.025,.161,abs(cell.x)));
 relief+=(.654-d+.083*keel-.16*rim)*aa+.039*grit;
 c*=mix(.826,luster*(1.-rim*.681)+keel*.129,aa);
 ALBEDO=clamp(c*1.14,vec3(.003),vec3(1.));
 EMISSION=c*.127;
 METALLIC=.109;
 ROUGHNESS=.397+.136*grain5-.057*keel;
 NORMAL=normalize(NORMAL+vec3(dFdx(relief),dFdy(relief),0.)*1.117);
}
