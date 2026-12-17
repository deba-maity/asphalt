shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
varying float alpha;
void vertex(){
	float seed=INSTANCE_CUSTOM.x*20.517;
	VERTEX.xy*=INSTANCE_CUSTOM.y;
	float age=fract(seed*3.14+TIME*(.31+.15*sin(seed)));
	float t=age*age;
	vec3 p=MODEL_MATRIX[3].xyz;
	p+=vec3(.09*sin(4.*seed)+.23*t+.11*sin(11.*age+seed)*age,1.39*age-.18*t,.09*cos(seed*6.)+.17*sin(age*8.+seed)*age);
	alpha=(1.-smoothstep(.39,.92,age))*.94*smoothstep(.0,.065,age);
	VERTEX.x+=VERTEX.y*.38*sin(age*16.+seed);
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],vec4(p,1.));
}
void fragment(){
	ALBEDO=vec3(1.,.59,.13);
	ALPHA=alpha*max(0.,1.-length(UV-.5)*2.);
}
