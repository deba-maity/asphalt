shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,shadows_disabled;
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
 float noise=sin(23.*v-4.*t+sin(53.*v+1.2*t))+.81*sin(103.*v-3.4*t+.23*sin(81.*v));
 VERTEX.xz*=.936+.21*noise;
 VERTEX.x+=v*(.077*sin(t-9.*v)+.061*noise);
 VERTEX.z+=v*(.125*cos(t-18.*v)+.043*noise);
}
void fragment(){
 float t=TIME*1.94;
 vec2 flow=vec2(37.*(point.x+.774*point.z)+phase,25.*point.y-t*2.77);
 float a=plasma(flow+1.16*plasma(flow*1.3+t*.71));
 float z=.73*a+.27*plasma(flow*2.91-t*.54);
 float travel=height+.51*(z-.5);
 float edge=abs(dot(normalize(NORMAL),normalize(VIEW)));
 float burn=clamp(travel+(core?-.12:.165)-.234*edge,0.,1.);
 if(burn>.884+.32*(1.-height))discard;
 vec3 fire=mix(vec3(1.741,1.136,.54),vec3(1.37,.416,.027),smoothstep(.03,.539,burn));
 fire=mix(fire,vec3(.92,.13,.018),smoothstep(.454,.881,burn));
 ALBEDO=fire*(.859+z*.282);
}
