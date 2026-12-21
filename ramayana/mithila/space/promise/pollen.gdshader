shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float dusk=0.;
varying vec3 gleam;
varying float falloff;
void vertex(){
	vec3 centre=MODEL_MATRIX[3].xyz;
	float seed=COLOR.r+13.42*INSTANCE_CUSTOM.x;
	float t=seed*53.6+TIME*(.292+.625*COLOR.g);
	float high=1.-smoothstep(.007,.058,dusk);
	float heat=sin(t*1.97+sin(t*.764));
	float flash=smoothstep(.13,.958,heat);
	float radius=length(MODEL_MATRIX[0].xyz);
	vec2 orbit=UV2*radius;
	orbit+=vec2(.44*sin(t*1.34)+.472*sin(t*.38),.68*cos(t*1.059));
	centre.xz+=orbit;
	centre.y+=mix(.451+1.593*COLOR.b,.732+2.864*COLOR.b,high)+.246*sin(t*.651);
	float d=distance(CAMERA_POSITION_WORLD,centre);
	float life=smoothstep(1.77,3.33,d)*(1.-smoothstep(12.,21.,d));
	float turn=.57+.43*sin(t*1.683);
	float width=mix(.142+.129*flash,.047+.027*turn,high)*life;
	vec4 eye=VIEW_MATRIX*vec4(centre,1.);
	eye.xy+=width*VERTEX.xy;
	POSITION=PROJECTION_MATRIX*eye;
	falloff=life*mix(flash,.107+.341*turn,high);
	gleam=mix(vec3(.936,1.,.304),vec3(1.,.823,.491),high);
}
void fragment(){
	vec2 q=UV*2.-1.;
	float radius=dot(q,q);
	float halo=.139*exp(-radius*5.59);
	float light=1.16*exp(-radius*69.7);
	ALBEDO=gleam*(light+halo);
	ALPHA=falloff;
}
