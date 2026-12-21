shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled,fog_disabled;

uniform vec3 seed_point=vec3(0.,2.33,-5.2);
uniform vec3 mark_color=vec3(1.,.66,.24);
uniform float age=0.;
uniform float wind=1.;
varying vec3 dye;

void vertex(){
	// Keep this small enough for the WebGL compatibility path. The same
	// instanced fletching, edge and shaft are swept along a ballistic arc.
	float band=floor(INSTANCE_CUSTOM.z*3.1);
	float trail=INSTANCE_CUSTOM.w;
	float left=INSTANCE_CUSTOM.x*2.-1.;
	float edge=abs(left);
	float delay=band*.169+.074*trail+.028*edge;
	float span=.296+.079*INSTANCE_CUSTOM.y+.048*trail+.051*band;
	float t=clamp((age-delay)/span,0.,1.);
	float pass=step(.001,t)*(1.-step(.999,t));
	vec3 landing=vec3(left*(13.+5.*band),.06+1.27*trail,-11.6-6.48*band-7.67*INSTANCE_CUSTOM.y);
	vec3 line=landing-seed_point;
	float h=mix(.67,4.17,INSTANCE_CUSTOM.y)+band*1.46+.67*edge;
	vec3 lift=vec3(wind*left*(.7+2.1*trail),h,0.);
	vec3 at=seed_point+t*line+4.*t*(1.-t)*lift;
	vec3 direction=normalize(line+4.*(1.-2.*t)*lift);
	vec3 across=normalize(cross(direction,normalize(CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(at,1.)).xyz)+vec3(.003,.002,0.)));
	vec2 shape=VERTEX.xy;
	float flare=1.+.51*trail;
	VERTEX=at+pass*(direction*shape.x*(.61+.62*trail)+across*shape.y*flare);
	float light=step(.77,trail)*(.24+.51*shape.x);
	dye=mix(vec3(.056,.035,.018),mark_color,light+.58*UV.x+.17*trail);
}
void fragment(){
	ALBEDO=dye;
}
