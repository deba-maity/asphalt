shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D flame : source_color,filter_linear_mipmap,repeat_disable;
uniform float clock = 0.0;
uniform bool interpolate = false;
varying float frame;
void vertex(){
	vec3 center=MODEL_MATRIX[3].xyz;
	vec3 delta=CAMERA_POSITION_WORLD-center;
	vec2 bearing=normalize(delta.xz+vec2(.0001));
	vec3 side=vec3(bearing.y,0.,-bearing.x);
	vec3 world=center+side*VERTEX.x*length(MODEL_MATRIX[0].xyz)+vec3(0.,VERTEX.y*length(MODEL_MATRIX[1].xyz),0.);
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(world,1.);
	frame=mod(clock*13.+dot(floor(center.xz),vec2(.97,2.11)),16.);
}
vec4 sample_frame(float f, vec2 uv){
	f=mod(f,16.);
	vec2 offset=vec2(mod(f,4.),floor(f/4.));
	return texture(flame,(offset+mix(vec2(.018),vec2(.982),uv))/4.);
}
void fragment(){
	vec4 fire=sample_frame(floor(frame),UV);
	if(interpolate){fire=mix(fire,sample_frame(floor(frame)+1.,UV),fract(frame));}
	ALBEDO=fire.rgb*vec3(1.09,1.02,.96);
	ALPHA=fire.a;
}
