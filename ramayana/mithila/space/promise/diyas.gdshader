shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
varying vec3 light;
void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	float seed=p.x*2.39+p.z*7.16;
	float flicker=.96+sin(seed+TIME*9.18)*.079+sin(seed*.93+TIME*7.34)*.086;
	float t=UV.x;
	if(UV.y>.5){
		VERTEX.x+=t*t*.008*sin(TIME*4.7+seed);
		VERTEX.y+=t*.049*(flicker-1.);
		light=mix(vec3(1.,.99,.75),vec3(1.,.49,.07),pow(t,1.7));
	}else{
		vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
		vec3 v=normalize(CAMERA_POSITION_WORLD-p);
		float rim=pow(max(0.,dot(n,normalize(v+vec3(-.3,.76,-.5)))),11.);
		light=vec3(.38,.152,.057)*(.6+.36*n.x+.36*n.y);
		light+=vec3(.369,.234,.085)*(rim+t*t*1.17*flicker);
	}
}
void fragment(){ALBEDO=light;}
