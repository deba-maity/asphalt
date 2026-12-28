shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
varying vec3 world;
varying float swell;
uniform float take;
float grain(vec2 p){
 vec3 a=fract(p.xyx*vec3(.1031,.1067,.1177));
 a+=dot(a,a.zyx+31.141);
 return fract((a.x+a.y)*a.z);
}
float sand(vec2 p){
 vec2 a=floor(p);
 vec2 f=smoothstep(vec2(.0),vec2(1.),fract(p));
 return mix(mix(grain(a),grain(a+vec2(1.,0.)),f.x),mix(grain(a+vec2(.0,1.)),grain(a+1.),f.x),f.y);
}
float swell_at(vec2 p){
 float r=length(p);
 return .089*sin(5.*r-3.53*take)*(1.-smoothstep(1.3,5.9,r))+.094*sin(1.66*p.x+.962*take+p.y*.823)+.076*cos(p.y*2.19+.27*take+sin(1.71*p.x))+.42*sand(p*.274+.41*take)-.174;
}
void vertex(){
 world=VERTEX;
 vec2 q=VERTEX.xz;
 float height=swell_at(q);
 float x=swell_at(q+vec2(.074,0.));
 float z=swell_at(q+vec2(0.,.074));
 VERTEX.y+=height;
 NORMAL=normalize(vec3(height-x,.074,height-z));
 swell=height;
}
void fragment(){
 vec2 p=world.xz;
 float r=length(p);
 float a=sand(p*1.371+take*.31);
 float b=sand(p*4.65+a);
 float h=sand(p*15.74+b*.673);
 float grit=sand(p*46.482);
 float f=sand(p*8.431+h*.341)+.552*h+.449*a;
 float crest=smoothstep(1.33,1.823,f+.441*swell);
 float foam=crest*(1.-smoothstep(4.25,8.14,r));
 foam+=smoothstep(.32,.473,swell)*b;
 foam+=.71*smoothstep(.411,.976,b*grit+a*.379)*(1.-smoothstep(1.,3.61,r));
 vec3 c=mix(vec3(.006,.024,.036),vec3(.04,.157,.185),clamp(swell+.227*a+.061*h,.0,1.));
 c*=.5+.637*smoothstep(1.4,4.4,r);
 c=mix(c,vec3(.64,.834,.884),foam);
 ALBEDO=c;
 ROUGHNESS=.425+.221*foam+.079*grit;
 SPECULAR=.157;
 METALLIC=.115;
 NORMAL=normalize(NORMAL+vec3(dFdx(f),dFdy(f),0.)*.491);
}