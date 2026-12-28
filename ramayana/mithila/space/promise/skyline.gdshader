shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

// Draw distant buildings and groves as opaque, depth-tested geometry.
// The vertex alpha channel marks lamp light, independent of time of day.
uniform float dusk = 0.;
uniform float reach = 183.;
uniform float fire = 0.;
varying vec3 world_point;

void vertex(){
	world_point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
	vec3 delta=CAMERA_POSITION_WORLD-world_point;
	vec3 normal=normalize(cross(dFdx(world_point),dFdy(world_point)));
	if(dot(normal,delta)<0.)normal=-normal;
	float sun=max(0.,dot(normal,normalize(vec3(-.42,.48,.72))));
	float upward=clamp(normal.y*.5+.5,0.,1.);
	vec3 sunlight=vec3(.33,.374,.435)+vec3(.196,.19,.207)*upward+sun*vec3(.83,.705,.454);
	vec3 moonlight=vec3(.135,.171,.246)+vec3(.06,.053,.1)*upward+sun*vec3(.241,.171,.147);
	vec3 color=COLOR.rgb*mix(sunlight,moonlight,dusk);
	float ember=fire*(.46+.54*max(0.,normal.z));
	color+=ember*vec3(.23,.063,.02);
	color=mix(color,vec3(1.,.649,.264)*(.819+.53*dusk),COLOR.a);
	float dist=length(delta);
	float haze=.08+.755*smoothstep(.105*reach,reach,dist);
	vec3 air=mix(vec3(.782,.774,.708),vec3(.213,.206,.30)+fire*vec3(.26,.073,.022),dusk);
	ALBEDO=mix(color,air,haze*(1.-.33*COLOR.a));
}
