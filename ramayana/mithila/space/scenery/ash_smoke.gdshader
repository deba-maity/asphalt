shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

uniform sampler2D earth : source_color, filter_linear_mipmap, repeat_enable;
uniform float dusk = .0;
varying vec2 noise_uv;
varying float depth;

void vertex() {
	float t=TIME*.917+MODEL_MATRIX[3].x*.731;
	VERTEX.x+=UV.y*(.63+.193*sin(t*1.553-4.22*UV.y));
	VERTEX.z+=UV.y*.163*cos(t*1.311-UV.y*4.174);
	noise_uv=UV*vec2(.757,1.793)+vec2(MODEL_MATRIX[3].x*.173,.0)-vec2(.063,.337)*t;
	depth=distance(CAMERA_POSITION_WORLD,(MODEL_MATRIX*vec4(VERTEX,1.)).xyz);
}

void fragment() {
	float u=UV.x;
	float v=UV.y;
	float body=texture(earth,noise_uv).r;
	float detail=texture(earth,noise_uv*vec2(1.941,1.491)+vec2(.061,.034)*TIME).g;
	float wisp=smoothstep(.207,.759,.661*body+.339*detail);
	float edge=smoothstep(.0,.54,4.*u*(1.-u));
	float heat=1.-smoothstep(.0,.15,v);
	float top=(1.-smoothstep(.391,.991,v))*smoothstep(.0,.174,v);
	vec3 cloud=mix(vec3(.179,.121,.097),vec3(.611,.537,.47),.31*v+detail*.527);
	ALBEDO=mix(cloud*(1.-.47*dusk),vec3(1.,.497,.124),heat);
	ALPHA=(1.-smoothstep(24.,58.,depth))*edge*(.532*top*wisp+.137*heat);
}
