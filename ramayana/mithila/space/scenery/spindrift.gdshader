shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, depth_draw_never;

// Integrate two samples through a windblown ellipsoid. Each sample follows
// the same physical draft across the valley as the camera turns or climbs.
uniform sampler2D wind : filter_linear_mipmap, repeat_enable;
uniform float dawn = .15;
varying vec3 eye;
varying vec3 side;
varying float distance_fade;

void vertex(){
	vec3 delta=CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz;
	vec3 axis_x=MODEL_MATRIX[0].xyz;
	vec3 axis_y=MODEL_MATRIX[1].xyz;
	vec3 axis_z=MODEL_MATRIX[2].xyz;
	eye=vec3(dot(axis_x,delta)/dot(axis_x,axis_x),
		dot(axis_y,delta)/dot(axis_y,axis_y),dot(axis_z,delta)/dot(axis_z,axis_z));
	side=VERTEX;
	distance_fade=smoothstep(6.,17.,length(delta));
}

float ripple(vec3 point){
	vec2 p=point.xz+vec2(.642,1.431)*point.y;
	vec2 drift=vec2(-.893,.361)*TIME;
	vec2 mass=texture(wind,(p+drift)*.019).rg;
	float detail=texture(wind,(p+drift*.71)*.061).b;
	return smoothstep(.224,.749,mass.r*.591+mass.g*.247+detail*.162);
}

void fragment(){
	vec3 view=normalize(side-eye);
	vec3 mid=eye-dot(eye,view)*view;
	float chord=1.-dot(mid,mid);
	float radius=sqrt(max(.0,chord));
	vec3 a=(MODEL_MATRIX*vec4(mid-view*radius*.416,1.)).xyz;
	vec3 b=(MODEL_MATRIX*vec4(mid+view*radius*.279,1.)).xyz;
	float cloud=.614*ripple(a)+.386*ripple(b);
	float cover=smoothstep(.051,.841,chord+cloud*.278-.141);
	vec3 mist=mix(vec3(.497,.581,.738),vec3(.734,.813,.879),dawn);
	ALBEDO=mist+vec3(.197,.141,.067)*smoothstep(-.57,.91,mid.y);
	ALPHA=distance_fade*cover*radius*(.087+.337*cloud);
}
