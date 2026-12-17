shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix, depth_draw_never;
varying float pulse;
varying vec3 towards_eye;
void vertex() {
	float k=UV2.x;
	pulse=.96+sin(k+TIME*9.18)*.079+sin(k*.93+TIME*7.34)*.086;
	towards_eye=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment() {
	float radius=length(UV);
	float contact=1.-smoothstep(.023,.094,radius);
	float light=(1.-smoothstep(.08,.345,radius))*pulse;
	vec3 direction=normalize(towards_eye);
	vec3 ray=normalize(vec3(-UV.x,.071,-UV.y));
	float gloss=pow(max(0.,dot(reflect(-ray,vec3(0.,1.,0.)),direction)),13.);
	vec3 lit=vec3(1.18,.568,.092)+vec3(.49,.42,.174)*gloss;
	float deep=contact*contact*.77;
	ALBEDO=mix(lit,vec3(.083,.027,.011),smoothstep(.03,.30,contact));
	ALPHA=max(deep,light*(.186+.29*gloss));
}
