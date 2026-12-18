shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled, blend_add;

varying float phase;
varying float tick;
void vertex(){
	vec3 base=MODEL_MATRIX[3].xyz;
	phase=fract(base.x*1.82+base.z*1.174)*6.283;
	tick=TIME*4.81+phase;
	float lift=sin(tick*.71)*.053+.013*cos(tick*2.143);
	VERTEX.y+=lift*smoothstep(-.1,.33,VERTEX.y);
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}

void fragment(){
	vec2 d=UV*2.-1.;
	d.x+=(.41*sin(tick+.842*d.y)+.163*cos(4.*tick-3.148*d.y))*(1.-d.y)*.49;
	float breath=.83+.17*sin(tick*1.33+d.x);
	float width=.11+.49*smoothstep(-.88,.514,d.y);
	float t=clamp(.53+.21*sin(tick-7.5*d.y+d.x*1.179)+.19*cos(tick*.89-d.x*9.715+d.y*2.33),.05,1.);
	float r=abs(d.x)/max(.1,width);
	float edge=smoothstep(-.84,.15,d.y+t*.29)*(1.-smoothstep(.426,.794,d.y));
	float heat=(1.-smoothstep(.0,.741+t*.4,r))*edge;
	vec3 core=mix(vec3(.967,.16,.018),vec3(1.,.843,.418),heat);
	ALBEDO=core*breath*1.17;
	ALPHA=heat*(.711+.29*t);
}
