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
 float theta=TAU*take/5.2;
 vec2 offset=vec2(cos(theta),sin(theta));
 return .164*sin(4.76*r-3.*theta)*(1.-smoothstep(1.3,5.9,r))
    +.126*sin(1.66*p.x+theta+p.y*.823)+.092*cos(p.y*2.19+theta+sin(1.71*p.x))
    +.501*sand(p*.274+.382*offset)-.184;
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
 float theta=TAU*take/5.2;
 float a=sand(p*1.371+.273*vec2(cos(theta),sin(theta)));
 float b=sand(p*4.65+a);
 float h=sand(p*15.74+b*.673);
 float grit=sand(p*46.482);
 float f=sand(p*8.431+h*.341)+.552*h+.449*a;
 float crest=smoothstep(1.33,1.823,f+.441*swell);
 float foam=crest*(1.-smoothstep(4.25,8.14,r));
 foam+=smoothstep(.32,.473,swell)*b*(1.-smoothstep(4.25,8.14,r));
 float ring=length(p+vec2(.473,.31))-.341*a-.182*b;
 foam+=1.039*smoothstep(.274,.818,b*grit+a*.419)*(1.-smoothstep(1.14,3.61,r));
 foam+=smoothstep(.668,1.438,b+a*h)*exp(-3.57*abs(ring-1.11));
 vec3 c=mix(vec3(.006,.024,.036),vec3(.04,.157,.185),clamp(swell+.227*a+.061*h,.0,1.));
 c*=.5+.637*smoothstep(1.4,4.4,r);
 c=mix(c,vec3(.52,.813,.884),clamp(foam,0.,.927));
 float haze=smoothstep(4.,14.,r);
 c=mix(c,vec3(.011,.029,.054),haze);
 ALBEDO=c;
 ROUGHNESS=.456+.166*foam+.052*grit+.176*haze;
 SPECULAR=.101*(1.-haze);
 METALLIC=.115;
 NORMAL=normalize(NORMAL+vec3(dFdx(f),dFdy(f),0.)*.317*(1.-haze));
}
