shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_add;
varying float glimmer;
varying float softened;
varying float lean;

void vertex() {
	vec3 source=MODEL_MATRIX[3].xyz;
	vec4 centre=VIEW_MATRIX*vec4(source,1.);
	float size=length(MODEL_MATRIX[0].xyz);
	float phase=source.x*2.39+source.z*7.16;
	glimmer=.94+.078*sin(phase+TIME*9.18)+.094*sin(phase*.93+TIME*7.34);
	// The far lamp is seen through the same long lens as the terrace.
    // Keep its glow in front of the wick so the geometry cannot stamp
    // a needle-sharp silhouette into the defocused halo.
    float zoom=abs(PROJECTION_MATRIX[1].y);
    softened=smoothstep(2.15,3.1,zoom)*smoothstep(3.45,5.3,-centre.z);
    lean=.012*(sin(phase+TIME*5.5)+.6*cos(phase+TIME*2.7));
    centre.z+=softened*size*.533;
    centre.xy+=VERTEX.xy*size*(1.+.121*softened);
	POSITION=PROJECTION_MATRIX*centre;
}

void fragment() {
	vec2 p=UV-.5;
	float r=dot(p,p);
	float glow=max(.0,exp2(-26.*r)-.014);
	float core=exp2(-238.*r);
	vec3 lamp=(glow*vec3(.239,.077,.013)+core*vec3(.513,.233,.048))*glimmer;
    vec2 flame=vec2(p.x-lean*(.5-p.y*5.),p.y+.011);
    float focus=exp2(-dot(flame*vec2(13.7,9.19),flame*vec2(13.7,9.19)));
    float radiance=exp2(-dot(p,p)*31.3);
    vec3 light=vec3(.25,.094,.027)*radiance+vec3(.631,.39,.17)*focus;
    ALBEDO=mix(lamp,light*glimmer,softened);
	ALPHA=.61;
}
