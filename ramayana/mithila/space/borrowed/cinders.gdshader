shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled,depth_draw_never,blend_add;

// Each spark is a tiny solid diamond under the same transform as the fire.
// A staggered period avoids a common burst when the scene starts.
varying float heat;
void vertex(){
	float a=UV.x;
	float seed=fract(a*.173);
	float age=fract(TIME*(.347+.422*seed)+a*.381);
	float u=sin(TIME*3.+a*.941-age*7.614);
	VERTEX.x+=.384*cos(a)+(.413*u+.322)*age;
	VERTEX.z+=.331*sin(a)+.287*cos(a-age*7.032)*age;
	VERTEX.y+=.481+age*(1.463+seed*1.321);
	heat=smoothstep(.031,.176,age)*(1.-smoothstep(.438,.93,age))*(.836+.14*u);
}
void fragment(){
	ALBEDO=vec3(1.,.431,.047)*1.451;
	ALPHA=heat;
}
