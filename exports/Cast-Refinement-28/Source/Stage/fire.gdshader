shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform float phase=.0;
varying float t;
varying float x;
void vertex(){
 t=UV.y;
 x=UV.x;
 float k=3.86*TIME+phase;
 float fat=1.+.063*sin(47.*t+k*3.6)+.12*sin(27.*t+64.*x+k*5.);
 VERTEX.xz*=fat;
 VERTEX.x+=.103*t*sin(k-7.*t+phase);
 VERTEX.z+=.067*t*cos(k-6.*t);
 VERTEX.y+=t*.12*cos(k+t*1.26);
}
void fragment(){
 float k=4.1*TIME+phase;
 float flame=.29*sin(5.*k+24.*x-t*24.)*t+.23*sin(k*3.+58.*x-t*13.)*t;
 float u=clamp(t+.201*sin(k+12.*x)-.074+flame,0.,1.);
 vec3 heat=mix(vec3(1.445,.942,.461),vec3(1.43,.348,.013),smoothstep(.1,.73,u));
 heat=mix(heat,vec3(.76,.023,.007),smoothstep(.65,.978,u));
 ALBEDO=heat;
}