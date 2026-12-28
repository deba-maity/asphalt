shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, depth_test_disabled, cull_disabled;
uniform sampler2D frame: hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform highp sampler2D depths: hint_depth_texture, repeat_disable, filter_nearest;
uniform float focus=1.4;
uniform float blur=1.;
uniform float warmth=.0;
uniform bool night=false;
uniform float side=.78;
uniform float exposure=1.;
uniform float sunlight=.0;
uniform float modelling=.0;
uniform bool continuous_light=false;
uniform float key_side=-1.;
const vec3 Y=vec3(.246,.667,.087);
void vertex(){POSITION=vec4(VERTEX.xy,1.,1.);}
// The studio uses the portable OpenGL renderer. Reconstruct a local tangent plane
// from nearest depth neighbours to darken true contact between actor and fittings.
float distance_at(vec2 p,vec2 terms){
 return 1./max(.001,textureLod(depths,p,0.).r*terms.x+terms.y);
}
// Use a broad key and a warm grazing bounce on the actual surface.
vec3 shape_light(vec3 c,vec3 nv,float mist){
 vec3 l=normalize(vec3(key_side*.87,.58,.336));
 vec3 b=normalize(vec3(-key_side*.703,.332,-.592));
 float key=smoothstep(-.573,.985,dot(nv,l));
 float wash=pow(clamp(dot(nv,b),.0,1.),1.73);
 float edge=pow(1.-clamp(nv.z,.0,1.),2.35);
 float fill=smoothstep(-.48,.79,dot(nv,normalize(vec3(0.,-.44,.34))));
 vec3 sun=mix(vec3(.718,.675,.682),vec3(1.125,1.093,1.019),key);
 float br=dot(c,Y);
 vec3 q=c*sun+vec3(.012,.018,.031)*fill;
 q+=vec3(.114,.039,.014)*br*(1.-key);
 float spill=smoothstep(.061,.307,br);
 vec3 edge_col=night?vec3(1.,.261,.065):vec3(1.,.672,.304);
 q+=edge_col*wash*(.168+.52*spill);
 q+=edge_col*edge*(.031+.115*spill)*smoothstep(-.132,.69,dot(nv,b));
 float spec=pow(clamp(dot(nv,normalize(vec3(.0,.0,1.)+l)),.0,1.),20.);
 q+=vec3(.107,.096,.084)*spec*smoothstep(.339,.851,br);
 return mix(c,q,modelling*(1.-mist));
}
float rise(vec2 uv,vec2 delta,float center,vec2 terms){
 // Reconstruct over three texels to suppress quantisation. Preserve
 // the one-sided gradient across actual silhouettes and metal edges.
 float a=distance_at(uv-3.*delta,terms)-center;
 float b=center-distance_at(uv+3.*delta,terms);
 if(continuous_light){
  // At a smoothly rounded crest the two axial slopes can be equal
  // and opposite. Cross-fade instead of switching the sample abruptly.
  float discontinuity=smoothstep(.00172,.00674,abs(a-b));
  float sigma=min(.00263,.00036+.134*(abs(a)+abs(b)));
  float favour_left=smoothstep(-sigma,sigma,abs(b)-abs(a));
  return mix(.5*(a+b),mix(b,a,favour_left),discontinuity)/3.;
 }
 float best=abs(a)<abs(b)?a:b;
 float fade=smoothstep(.00053,.00377,abs(a-b));
 return mix(.5*(a+b),best,fade)/3.;
}
vec3 contacts(vec2 uv,vec2 terms,vec2 px,float focal,float d,float jitter){
 float pixel_world=d/focal;
 vec3 normal=normalize(vec3(-rise(uv,vec2(px.x,0.),d,terms),-rise(uv,vec2(0.,px.y),d,terms),pixel_world));
 vec3 key=normalize(vec3(.56,.72,.583));
 float occlusion=.0;
 float amber=.0;
 float extent=min(.078,pixel_world*91.);
 vec2 step_uv=px/pixel_world;
 const int taps=32;
 for(int i=0;i<taps;i++){
  float k=float(i)+.25+jitter*.72;
  float phi=2.399963*k+5.71*jitter;
  float j=k/float(taps);
  vec2 delta=round(vec2(cos(phi),sin(phi))*(2.1+extent/pixel_world*j*j))*pixel_world;
  float dz=d-distance_at(uv+delta*step_uv,terms);
  vec3 ray=vec3(delta,dz);
  float len=length(ray);
  float step_angle=max(.0,(dot(normal,ray)-.00093)/len-.154);
  float fade=1.-smoothstep(extent*.26,extent*1.42,len);
  occlusion+=step_angle*fade;
  amber+=step_angle*fade*max(.0,dot(key,ray/len));
 }
 float shadow=.0;
 float ndl=clamp(dot(normal,key),0.,1.);
 for(int i=0;i<15;i++){
  float k=(float(i)+.48+jitter*.71)/15.;
  float t=extent*1.79*k*k+.001;
  vec2 probe=uv+key.xy*t*step_uv;
  float pen=d-distance_at(probe,terms)-key.z*t;
  float depth_fade=1.-smoothstep(.022,.058,pen);
  float gap=.0019+pixel_world*1.1+.164*t;
  shadow+=smoothstep(gap,gap+.004+.101*t,pen)*depth_fade;
 }
 shadow*=.055;
 float ao=clamp((occlusion*1.72+amber*.48)/float(taps),0.,.49);
 float directional=clamp(shadow*1.62,0.,.275)*(.33+.67*ndl);
 return max(vec3(.47,.437,.428),(1.-ao*vec3(.938,1.04,1.1))*(1.-directional*vec3(1.04,1.,.872)));
}
void fragment(){
 vec2 uv=SCREEN_UV;
 vec2 terms=vec2(INV_PROJECTION_MATRIX[2].w,INV_PROJECTION_MATRIX[3].w);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 terms=vec2(terms.x*2.,terms.y-terms.x);
#endif
 float defocus=1.-focus*(textureLod(depths,uv,0.).r*terms.x+terms.y);
 float background=smoothstep(.218,.515,defocus);
 float dof=smoothstep(.212,.67,defocus)*blur;
 vec3 src=textureLod(frame,uv,.0).rgb;
 vec3 c=src;
 if(defocus<.379){
  float jitter=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
  float f=VIEWPORT_SIZE.y*PROJECTION_MATRIX[1][1]*.5;
  float d=distance_at(uv,terms);
  c*=mix(contacts(uv,terms,1./VIEWPORT_SIZE,abs(f),d,jitter),vec3(1.),smoothstep(.207,.379,defocus));
 }
 if(modelling>.0 && defocus<.321){
  float dx=distance_at(uv,terms)/abs(VIEWPORT_SIZE.y*PROJECTION_MATRIX[1][1]*.5);
  vec2 offset=vec2(clamp((continuous_light?.000791:.00117)/dx,1.,5.))/VIEWPORT_SIZE;
  vec3 nv=normalize(vec3(-rise(uv,vec2(offset.x,0.),distance_at(uv,terms),terms),-rise(uv,vec2(0.,offset.y),distance_at(uv,terms),terms),dx*offset.x*VIEWPORT_SIZE.x));
  c=shape_light(c,nv,smoothstep(.186,.321,defocus));
 }
 if(dof>.01){
  vec3 acc=vec3(.0);
  float weight=.0001;
  float lod=max(.5,log2(max(1.,VIEWPORT_SIZE.y*.0072*dof)));
  float noise=.047*fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.00583715,-.06711056))));
  for(int i=0;i<85;i++){
   float j=float(i);
   float phi=2.399963*j+noise;
   vec2 dir=vec2(cos(phi),sin(phi))*sqrt(j+.5);
   vec2 p=uv+dir*vec2(VIEWPORT_SIZE.y/VIEWPORT_SIZE.x,1.)*dof*.00212;
   float b=smoothstep(.19,.427,1.-focus*(textureLod(depths,p,0.).r*terms.x+terms.y));
   vec3 v=textureLod(frame,p,lod).rgb;
   float a=b*(.62+dot(v,v)*1.31+smoothstep(.696,.963,v.r)*1.68);
   acc+=a*v;
   weight+=a;
  }
  c=mix(c,acc/weight,smoothstep(.0,.135,dof)*smoothstep(.0002,.93,weight));
 }
 vec3 glow=textureLod(frame,uv,4.5).rgb;
 vec3 wide=textureLod(frame,uv,6.).rgb;
 c+=max(vec3(.0),glow-.556)*vec3(.23,.17,.09);
 c+=max(vec3(.0),wide-.486)*.074;
 vec2 sun=(uv-vec2(side,1.07))*vec2(1.,.73);
 float pool=exp(-dot(sun,sun)*5.5);
 float strength=night?.74:1.;
 vec3 veil=(night?vec3(.23,.048,.021):vec3(.29,.159,.047))*pool;
 c+=(1.-c*.92)*veil*(.883*background+.085);
 c=mix(c,c*vec3(.797,.875,.979)+vec3(.018,.023,.034),background*.66);
 if(sunlight>.001){
  float gold=smoothstep(.178,.657,dot(c,Y));
  vec3 honey=mix(vec3(.093,.076,.053),vec3(.383,.281,.133),gold);
  vec3 reflection=vec3(.254,.139,.065)*pool;
  c+=sunlight*(1.-c)*((honey+reflection)*background+.069*pool);
  c*=mix(vec3(1.),vec3(1.043,1.011,.962),sunlight);
  c+=vec3(.136,.083,.043)*max(wide.r-.44,.0)*sunlight;
 }
 if(night){
  float small=dot(c,vec3(.226,.578,.196));
  c=mix(c,vec3(small),.087);
  vec3 dusk=c*vec3(.757,.713,.773)+vec3(.023,.019,.022);
  float dark=smoothstep(.176,.61,small);
  c=mix(c,dusk,background*(.87-.66*dark));
  c+=max(vec3(.0),wide-.341)*vec3(.26,.124,.061)*background;
  float edge=1.-smoothstep(.11,.462,distance(uv,vec2(.56,.486)));
  c*=mix(1.,.744+.256*edge,background);
 }
 if(modelling>.0){
  float matte=smoothstep(.358,.834,dot(c,Y));
  float rays=1.-smoothstep(.0,.253,abs(uv.x-side+(uv.y-.95)*(.375*key_side)));
  vec3 light=night?vec3(.935,.461,.261):vec3(1.,.763,.411);
  c*=mix(vec3(1.),mix(vec3(.632,.669,.703),vec3(1.01,.971,.94),matte),background*modelling);
  c+=light*(1.-c)*pool*(.117*rays+.044)*modelling*background;
 }
 float v=dot(c,Y);
 c=mix(vec3(v),c,1.015);
 c+=vec3(.061,.023,-.024)*warmth*v;
 c+=vec3(-.009,.006,.031)*pow(max(.0,1.-v),2.7);
 c=clamp(c*exposure,vec3(.0),vec3(1.));
 c=mix(c,c*c*(3.-2.*c),.137);
 c+=vec3(.015,.018,.033)*strength;
 vec2 q=(uv-.5)*vec2(1.23,.92);
 c*=1.-.325*smoothstep(.023,.611,dot(q,q));
 float grain=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.00583715,-.06711056))));
 c+=(grain-.5)*.008;
 ALBEDO=clamp(c,.0,1.);
 ALPHA=1.;
}