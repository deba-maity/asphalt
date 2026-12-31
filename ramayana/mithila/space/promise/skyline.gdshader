shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

// Draw distant buildings and groves as opaque, depth-tested geometry.
// Alpha tags 0.02 and 0.047 distinguish distant foliage and paving.
// Higher values mark lamp light, independent of time of day.
uniform float dusk = 0.;
uniform float reach = 183.;
uniform float fire = 0.;
uniform sampler2D canopy : source_color, filter_linear_mipmap, repeat_enable;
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
	float detail=texture(canopy,world_point.xz*.166+world_point.y*vec2(.274,-.164)).g;
	if(COLOR.a>.01 && COLOR.a<.032){
		vec2 branch=vec2(world_point.x+world_point.z*.528,world_point.y+world_point.z*.34);
		float leaf=texture(canopy,branch*.437).g;
		float value=smoothstep(.174,.628,mix(detail,leaf,.45));
		color*=.71+.93*value;
		color+=vec3(.149,.141,.04)*value*upward*(1.-dusk);
	}
	float ember=fire*(.46+.54*max(0.,normal.z));
	color+=ember*vec3(.23,.063,.02);
	vec2 block=world_point.xz*vec2(.81,1.28);
	vec2 uv=abs(fract(block)-.5);
	vec2 joint=smoothstep(vec2(.415),vec2(.47)+fwidth(block),uv);
	if(COLOR.a>.038 && COLOR.a<.055){
		vec2 lane=mod(world_point.xz-vec2(1.721,-14.583)+vec2(2.24,2.316),vec2(4.48,4.632))-vec2(2.24,2.316);
		float lamp=exp(-.641*dot(lane,lane));
		color+=COLOR.rgb*vec3(.329,.23,.191)*(.31+detail)+vec3(.275,.127,.053)*lamp;
		color*=1.-.18*max(joint.x,joint.y);
	}
	float lit=COLOR.a>.061 ? COLOR.a : 0.;
	color=mix(color,vec3(1.,.649,.264)*(.819+.53*dusk),lit);
	float dist=length(delta);
	float haze=.058+.592*smoothstep(.153*reach,1.187*reach,dist);
	vec3 air=mix(vec3(.703,.714,.675),vec3(.213,.206,.30)+fire*vec3(.26,.073,.022),dusk);
	ALBEDO=mix(color,air,haze*(1.-.33*lit));
}
