shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_add;
varying float glimmer;

void vertex() {
	vec3 source=MODEL_MATRIX[3].xyz;
	vec4 centre=VIEW_MATRIX*vec4(source,1.);
	float size=length(MODEL_MATRIX[0].xyz);
	float phase=source.x*2.39+source.z*7.16;
	glimmer=.94+.078*sin(phase+TIME*9.18)+.094*sin(phase*.93+TIME*7.34);
	centre.xy+=VERTEX.xy*size;
	POSITION=PROJECTION_MATRIX*centre;
}

void fragment() {
	vec2 p=UV-.5;
	float r=dot(p,p);
	float glow=max(.0,exp2(-26.*r)-.014);
	float core=exp2(-238.*r);
	ALBEDO=(glow*vec3(.239,.077,.013)+core*vec3(.513,.233,.048))*glimmer;
	ALPHA=.61;
}
