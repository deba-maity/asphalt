shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying float arc;
varying float seed;
void vertex(){
 arc=clamp((VERTEX.y-.142)/.056,0.,1.);
 seed=atan(VERTEX.z,VERTEX.x);
 VERTEX.x+=arc*arc*.006*(sin(TIME*5.6+seed)+.61*sin(TIME*12.3-3.*seed));
 VERTEX.y+=arc*arc*.009*(.8*sin(TIME*3.7-seed)-.31*cos(TIME*9.73+seed));
}
void fragment(){
 float c=pow(abs(dot(NORMAL,VIEW)),1.7);
 float core=c*(1.-smoothstep(.14,.91,arc));
 ALBEDO=mix(vec3(1.,.427,.098),vec3(1.,.917,.587),.27*arc+core*.75);
 EMISSION=vec3(.998,.507,.047)*(.33+.37*arc)+vec3(.91,.81,.62)*core;
}
