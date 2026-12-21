shader_type spatial;
render_mode unshaded, blend_mul, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
varying vec2 p;
varying flat vec4 sole;
void vertex(){
	p=VERTEX.xz;
	sole=INSTANCE_CUSTOM;
}
void fragment(){
	// Heel and forefoot lift at different times. Each point along the
	// sole sees a different fraction of sky as the foot rolls through.
	float half_span=.5*sole.x;
	float u=smoothstep(-half_span-.003,half_span+.003,p.y);
	float h=mix(sole.y,sole.z,u);
	float width=mix(.042,.058,u);
	vec2 q=vec2(p.x,p.y-clamp(p.y,-half_span,half_span));
	float d2=dot(q,q);
	float spread=.036+.49*h;
	float core=1.-smoothstep(width*.36,width+spread,sqrt(d2));
	float support=core*exp(-19.*h);
	float area=.012+.203*h;
	float soft=exp(-d2/area)*(.93/(1.+7.1*h));
	float leg=exp(-dot(p,p)*10.7)*(.91/(1.+2.93*h));
	float block=(.474*support+.315*soft+.159*leg)*sole.w;
	ALBEDO=vec3(1.)-vec3(.91,.89,.835)*min(block,.846);
	ALPHA=1.;
}
