shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled, fog_disabled;
uniform sampler2D painting : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool textured=true;
uniform vec3 tint=vec3(1.);
uniform bool rock=false;
uniform bool leaf=false;
uniform bool floor_tile=false;
uniform bool night=false;
uniform bool gold=false;
uniform bool wide_stance=false;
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
void fragment(){
 vec2 pos=world.xz;
 vec2 uv=pos+vec2(.01,0.);
 float radius=length(pos);
 float ang=atan(uv.y,uv.x);
 float grit=noise(pos*72.)*.21+noise(pos*44.)*.28+.51*noise(pos*6.);
 float grain=smoothstep(.35,.786,grit);
 float joint=abs(fract(radius*.926+.084)-.5);
 float radial=abs(fract(ang*5.73+.01)-.5);
 float edges=1.-smoothstep(.008,.013,min(joint,radial));
 float petal=abs(radius-(1.408+.323*cos(ang*16.)));
 float bloom=abs(radius-(1.389+.193*cos(ang*16.+3.14159)));
 float band=min(abs(radius-1.87),abs(radius-1.965));
 float pattern=1.-smoothstep(.004,.019,min(min(petal,bloom),band));
 vec3 base=mix(vec3(.041,.047,.086),vec3(.136,.116,.129),grit);
 base*=1.-.693*edges;
 base=mix(base,vec3(.636,.348,.113),pattern*.74);
 float left=abs(pos.x+.34*pos.y+1.489)-grain*.234;
 float right=abs(pos.x-.39*pos.y-1.66)-grain*.256;
 base+=vec3(1.,.363,.049)*(.691*(1.-smoothstep(-.5,.478,min(right,left)))+.21*exp(-min(right,left)))*grain;
 float d=min(footprint(world.xz,heel_a.xz,toe_a.xz),footprint(world.xz,heel_b.xz,toe_b.xz));
 float occlude=.58*exp(-d*22.)+.47*exp(-d*284.)+.524*exp(-dot(pos,pos)*1.74);
 if(wide_stance){
  vec2 pad=vec2(abs(pos.x)-1.425,pos.y+sign(pos.x)*.202-.658);
  occlude+=.62*exp(-dot(pad,pad*vec2(2.9,1.3)))+.51*exp(-dot(pad,pad*vec2(4.7,2.5)));
 }
 base*=1.-min(.986,occlude);
 EMISSION=base;
 ALBEDO=base*.53;
 ROUGHNESS=.49;
}
