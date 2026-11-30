shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D plume : source_color, filter_linear_mipmap, repeat_disable;
uniform float fire_time = 0.0;
varying float heading;
varying float frame_clock;

void vertex() {
	vec3 position = MODEL_MATRIX[3].xyz;
	vec3 view = CAMERA_POSITION_WORLD-position;
	vec2 bearing = length(view.xz)>.001 ? normalize(view.xz) : vec2(0.0,1.0);
	vec3 right = vec3(bearing.y,0.0,-bearing.x);
	vec3 toward = vec3(bearing.x,0.0,bearing.y);
	// The base stays on the coals even when the camera passes over the bowl.
	vec3 up = normalize(mix(vec3(0.0,1.0,0.0),normalize(cross(normalize(view),right)),.24));
	vec3 point = position + right*VERTEX.x*length(MODEL_MATRIX[0].xyz) + up*VERTEX.y*length(MODEL_MATRIX[1].xyz);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(point,1.0);
	heading = mod(-atan(bearing.x,bearing.y)/6.2831853+1.0,1.0)*4.0;
	frame_clock = mod(fire_time*20.0+dot(position.xz,vec2(2.71,1.37)),32.0);
}

vec4 plume_sample(vec2 uv, float frame, float view) {
	frame = mod(frame,32.0);
	vec2 tile = vec2(mod(frame,8.0),floor(frame/8.0)+mod(view,4.0)*4.0);
	vec4 gas = texture(plume,(tile+mix(vec2(.016),vec2(.984),uv))/vec2(8.0,16.0));
	return vec4(gas.rgb*gas.a,gas.a);
}

void fragment() {
	float frame = floor(frame_clock);
	float side = floor(heading);
	vec4 front = mix(plume_sample(UV,frame,side),plume_sample(UV,frame+1.0,side),fract(frame_clock));
	vec4 next = mix(plume_sample(UV,frame,side+1.0),plume_sample(UV,frame+1.0,side+1.0),fract(frame_clock));
	vec4 gas = mix(front,next,smoothstep(.12,.88,fract(heading)));
	ALBEDO = gas.rgb/max(.001,gas.a)*1.27;
	ALPHA = gas.a;
}
