shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;
// Focus distance in metres. Only the opaque 3D world reaches this pass.
// The transparent flame, drifting sparks and all caption controls are rendered later.
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth_buffer : hint_depth_texture, repeat_disable, filter_nearest;
uniform float distance_m = 2.3;
uniform float stop = 1.;
void vertex(){
	POSITION=vec4(VERTEX.xy,1.,1.);
}
void fragment(){
	vec2 p=SCREEN_UV;
	float z=textureLod(depth_buffer,p,0.).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	z=z*2.-1.;
#endif
	vec4 view=INV_PROJECTION_MATRIX*vec4(0.,0.,z,1.);
	float defocus=abs(1.+distance_m*view.w/min(-.0001,view.z));
	float radius=stop*smoothstep(.085,.68,defocus);
	vec3 mid=textureLod(frame,p,0.).rgb;
	if(radius>.025){
		vec2 disc=vec2(.0,.0052)*radius;
		vec2 pitch=vec2(VIEWPORT_SIZE.y/VIEWPORT_SIZE.x,1.);
		mat2 rotate=mat2(vec2(-.737369,.67549),vec2(-.67549,-.737369));
		vec3 sum=mid*mid;
		for(int i=0;i<12;i++){
			vec2 delta=disc*pitch*sqrt((float(i)+.62)/12.);
			vec3 s=textureLod(frame,p+delta,0.).rgb;
			sum+=s*s;
			disc=rotate*disc;
		}
		mid=sqrt(sum/13.);
	}
	ALBEDO=mid;
}
