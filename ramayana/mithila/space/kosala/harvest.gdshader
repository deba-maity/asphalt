shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 stalk;
varying vec3 radiance;
void vertex(){
	stalk=VERTEX;
	vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	float sun=clamp(.48+.52*dot(n,normalize(vec3(-.54,.69,.49))),.0,1.);
	float shade=.55+.45*smoothstep(.01,.29,stalk.y);
	radiance=COLOR.rgb*shade*mix(vec3(.537,.512,.509),vec3(1.238,1.19,1.054),sun);
}
void fragment(){
	vec2 uv=vec2(stalk.x+stalk.z*.76,stalk.y);
	float vein=texture(grain,uv*vec2(9.8,.813)).g;
	ALBEDO=radiance*(.792+.873*vein);
}
