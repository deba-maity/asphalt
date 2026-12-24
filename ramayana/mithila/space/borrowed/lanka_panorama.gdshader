shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D landscape : source_color, filter_linear_mipmap, repeat_disable;
uniform float ember = 0.;
varying vec3 ray;
void vertex() {
	ray=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-CAMERA_POSITION_WORLD;
}
void fragment() {
	vec3 d=normalize(ray);
	float lon=atan(d.x,-d.z)/6.283185+.5;
	float x=1.-abs(fract(lon*1.65+.25)*2.-1.);
	float y=.5-(asin(clamp(d.y,-1.,1.))-.165)/1.24;
	vec3 plate=texture(landscape,vec2(x,clamp(y,.004,.996))).rgb;
	vec3 sky=mix(plate*vec3(.46,.51,.673),vec3(.046,.046,.129),smoothstep(-.02,.64,-y));
	vec3 glow=vec3(.42,.155,.07)*(1.-smoothstep(-.19,.397,d.y));
	ALBEDO=sky+glow*ember;
}