shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, depth_draw_never;

// Each small flame has its own volume and origin on the broken rungs.
// Keep the coals fixed and let the wind move the tips towards the east.
uniform sampler2D earth : source_color, filter_linear_mipmap, repeat_enable;
uniform float dusk = .0;
varying vec3 local;
varying float lift;
varying float depth;
varying float glance;

void vertex() {
	float high=UV.y;
	float t=TIME*3.941+MODEL_MATRIX[3].x*.517+UV.x*32.268;
	float twist=t*.736-high*3.761;
	VERTEX.x+=high*(.211+.183*cos(twist)+.114*sin(t*.43));
	VERTEX.z+=high*.111*cos(t*.74-1.431*high);
	VERTEX.y+=high*(.189*cos(t)+.092*sin(2.697*t));
	lift=high;
	local=VERTEX;
	vec3 eye=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	depth=length(eye);
	glance=abs(dot(normalize(MODEL_NORMAL_MATRIX*NORMAL),eye/max(.001,depth)));
}

void fragment() {
	vec2 p=local.xy*vec2(.337,.711)+vec2(local.z*.19,-TIME*.593);
	float grain=texture(earth,p).g-.413;
	float heat=clamp(1.-lift+.711*grain,.0,1.);
	vec3 flame=mix(vec3(.89,.151,.047),vec3(1.353,.67,.149),smoothstep(.1,.74,heat));
	vec3 core=mix(flame,vec3(1.491,1.244,.714),smoothstep(.673,.983,heat));
	ALBEDO=core;
	ALPHA=(.482+.149*dusk+.329*glance)*smoothstep(.041,.62,heat)*(1.-smoothstep(36.,64.,depth));
}
