shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 ember=vec3(1.,.72,.25);
varying float life;
void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	vec3 across=INV_VIEW_MATRIX[0].xyz;
	vec3 up=INV_VIEW_MATRIX[1].xyz;
	float span=INSTANCE_CUSTOM.x;
	float t=INSTANCE_CUSTOM.y;
	p+=(across*(VERTEX.x*cos(t)-VERTEX.y*sin(t))+up*(VERTEX.y*cos(t)+VERTEX.x*sin(t)))*span;
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.);
	life=INSTANCE_CUSTOM.z;
}
void fragment(){
	vec2 q=UV*2.-1.;
	float r=length(q);
	float dust=pow(max(.0,1.-r),2.);
	float core=(1.-smoothstep(.0,.071,r));
	float ray=.371*(1.-smoothstep(.0,.074,abs(q.x)))*(1.-r);
	ALBEDO=ember+core*vec3(.11,.3,.51);
	ALPHA=life*(1.37*dust+core+max(.0,ray));
}
