shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform float age=.0;
varying float opacity;
void vertex(){
	vec4 seed=INSTANCE_CUSTOM;
	float fall=fract(seed.r*8.17+age*(1.16+seed.g*.64));
	float z=seed.b<.5?1.683+seed.b*.73:2.146-5.54*(seed.a-.5);
	float x=seed.b<.5?(seed.a*2.-1.)*2.503:(seed.r<.5?-1.:1.)*(2.67+seed.b*.29);
	float y=2.177-2.153*fall*fall;
	vec3 point=vec3(x-.034*fall,y,z);
	vec3 v=vec3(-.057,.044+fall*.251,-.032);
	VERTEX=point+INV_VIEW_MATRIX[0].xyz*VERTEX.x*(.008+.013*seed.g)+v*VERTEX.y;
	float range_to=length((MODEL_MATRIX*vec4(point,1.)).xyz-CAMERA_POSITION_WORLD);
	opacity=(.281+.371*seed.r)*smoothstep(.31,1.19,range_to);
}
void fragment(){
	ALBEDO=vec3(.77,.835,.857);
	ALPHA=opacity*(1.-abs(UV.x*2.-1.))*smoothstep(.0,.207,UV.y)*(1.-smoothstep(.331,.96,UV.y));
}
