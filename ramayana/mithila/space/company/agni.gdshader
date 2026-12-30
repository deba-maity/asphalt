shader_type spatial;
render_mode unshaded, fog_disabled, cull_back, shadows_disabled, depth_draw_never;
uniform bool core;
varying vec3 point;
varying float phase;
varying float height;
float rand(vec2 q){
 vec3 v=fract(vec3(q.xyx)*.11783);
 v+=dot(v,v.yzx+29.78);
 return fract((v.x+v.y)*v.z);
}
float plasma(vec2 q){
 vec2 p=floor(q);
 vec2 u=fract(q);
 vec2 w=u*u*(3.-2.*u);
 return mix(mix(rand(p),rand(p+vec2(1.,0.)),w.x),mix(rand(p+vec2(0.,1.)),rand(p+vec2(1.)),w.x),w.y);
}
void vertex(){
 phase=dot(MODEL_MATRIX[3].xyz,vec3(76.,13.,91.));
 point=VERTEX;
 height=clamp(VERTEX.y*(core?3.16:5.37),0.,1.);
 float v=VERTEX.y;
 float t=TIME*4.9+phase;
 float noise=sin(31.*v-1.4*t+sin(36.*v+1.2*t))+.61*sin(79.*v-1.7*t+.16*sin(71.*v));
 VERTEX.xz*=1.116+.15*noise;
 VERTEX.x+=v*(.071*sin(t-9.*v)+.027*noise);
 VERTEX.z+=v*(.082*cos(t-18.*v)+.019*noise);
}
void fragment(){
 float t=TIME*1.94;
 vec2 flow=vec2(37.*(point.x+.774*point.z)+phase,25.*point.y-t*2.77);
 float a=plasma(flow+1.16*plasma(flow*1.3+t*.71));
 float z=.73*a+.27*plasma(flow*2.91-t*.54);
 float travel=height+.51*(z-.5);
 float edge=abs(dot(normalize(NORMAL),normalize(VIEW)));
 float burn=clamp(travel+(core?-.12:.165)-.234*edge,0.,1.);
 float opacity=(.22+.67*sqrt(edge))*(1.-smoothstep(.51,1.056,burn));
 float heart=(1.-smoothstep(.04,.375,burn))*(.75+.25*z);
 vec3 fire=mix(vec3(1.91,1.316,.604),vec3(1.47,.45,.037),smoothstep(.03,.539,burn));
 fire=mix(fire,vec3(1.24,.181,.018),smoothstep(.454,.881,burn));
 ALBEDO=fire*(.861+z*.282);
 EMISSION=vec3(.411,.267,.109)*heart;
 ALPHA=clamp(opacity*(1.15-.34*height+.226*z),.01,.984);
}
