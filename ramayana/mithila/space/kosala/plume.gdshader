shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D swirl : filter_linear_mipmap, repeat_enable;
uniform float elapsed=0.;
void vertex(){
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	vec2 p=vec2(UV.x-.5,1.-UV.y);
	float age=elapsed*.133;
	float breeze=.168*p.y-.062+sin(6.358*p.y+age)*.053*p.y;
	vec2 at=vec2(p.x-breeze,p.y-age);
	float eddy=texture(swirl,at*vec2(.67,.81)).r-.5;
	float folds=texture(swirl,at*vec2(.413,.585)+vec2(.476,age*.296)).g-.5;
	float spread=.034+.179*p.y;
	float delta=at.x+(.076*eddy+.086*folds)*(.31+p.y);
	float mass=exp(-delta*delta/(spread*spread));
	float shade=clamp(.53+eddy*.87+folds*.97,.15,.97);
	ALBEDO=mix(vec3(.216,.207,.196),vec3(.903,.874,.788),.43+.65*shade);
	ALPHA=mass*shade*(1.-smoothstep(.22,1.,p.y))*smoothstep(.0,.037,p.y)*(1.-smoothstep(.32,.497,abs(p.x)));
}
