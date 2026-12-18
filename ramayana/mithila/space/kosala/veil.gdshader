shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform float clock=0.;
uniform float density=1.;
varying float r;
void vertex(){
	r=MODEL_MATRIX[3].x*1.37147;
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	VERTEX.x+=.52*sin(r+clock*.661);
}
void fragment(){
	vec2 offset=vec2(.02*clock+.335*r,.067*clock);
	vec2 p=vec2(UV.x-.5,.54-UV.y);
	float a=texture(noise_map,p*.467+offset).g;
	float b=texture(noise_map,p*.736+offset*1.42).r;
	float energy=smoothstep(.063,.957,(a+b)*.541);
	float mass=1.-smoothstep(.027,.21,dot(p,p));
	ALBEDO=mix(vec3(.529,.382,.219),vec3(.903,.756,.559),.82*energy);
	ALPHA=density*mass*(.054+energy*.242);
}
