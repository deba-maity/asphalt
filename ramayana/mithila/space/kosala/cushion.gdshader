// Contact on the raised silk, above the district's ground shadow receiver.
// The same prop is carried, lifted and handed over. Let the shadow soften
// and disappear as soon as it leaves the cushion.
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;
uniform vec3 rest;
varying float height;

void vertex() {
	vec3 offset=MODEL_MATRIX[3].xyz-rest;
	height=length(offset);
	vec3 landing=rest+vec3(VERTEX.x,.007,VERTEX.z);
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(landing,1.);
}

void fragment(){
	vec2 p=(UV-.5)*vec2(.526,.476);
	float inset=.093+.008*sin(p.y*13.3);
	p.x=abs(p.x)-inset;
	p.y-=clamp(p.y,-.113,.109);
	float gap=length(p)-.058;
	float spread=.011+.26*height;
	float shadow=1.-smoothstep(-.014,.014+spread,gap);
	float broad=1.-smoothstep(-.061,.079+spread,gap);
	ALBEDO=vec3(.055,.011,.026);
	ALPHA=(.423*shadow+.361*broad)*(1.-smoothstep(.002,.121,height));
}
