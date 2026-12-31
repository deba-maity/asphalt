shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying vec3 land;
varying vec3 slope;
uniform float dusk = 0.;
uniform bool district = false;
uniform bool snow = false;
uniform bool coast = false;

void vertex() {
	slope = MODEL_NORMAL_MATRIX * NORMAL;
	land = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}

float mottling(vec2 p) {
	vec2 b = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	vec4 d = dot(b, vec2(37.,157.)) + vec4(0.,37.,157.,194.);
	vec4 v = fract(sin(d)*4135.46);
	return mix(mix(v.x,v.y,f.x),mix(v.z,v.w,f.x),f.y);
}

void fragment() {
	vec3 n = normalize(slope + vec3(0.,.0001,0.));
	float dist = distance(land, CAMERA_POSITION_WORLD);
	float noise = mottling(land.xz*.62 + land.y*.16);
	float leaf = mix(mottling(land.xz*2.24),noise,.66);
	float rock = smoothstep(.28,.83,1.-n.y+.28*noise);
	float ridge = smoothstep(6.,26.,land.y);
	vec3 green = mix(vec3(.105,.197,.157),vec3(.356,.406,.203),leaf);
	vec3 stone = mix(vec3(.329,.276,.227),vec3(.584,.483,.37),noise);
	vec3 base = mix(green,stone,max(rock,ridge));
	if(snow) {
		float line=smoothstep(19.,37.,land.y+8.*noise);
		base=mix(base,vec3(.813,.876,.908),line*smoothstep(.15,.72,n.y));
	}
	if(coast) {
		float sand=1.-smoothstep(.3,2.7,land.y+noise*.61);
		base=mix(base,vec3(.681,.545,.33),sand);
		base=mix(base,vec3(.104,.29,.316),1.-smoothstep(-.89,.03,land.y));
	}
	float sun = max(0.,dot(n,normalize(vec3(-.42,.48,.72))));
	base *= vec3(.68,.74,.82) + sun*vec3(.86,.71,.49);
	float haze = .118 + .719*smoothstep(43.,district ? 324. : 286.,dist) + .152*(1.-smoothstep(0.,13.,land.y));
	vec3 air = mix(vec3(.842,.793,.704),vec3(.558,.688,.771),smoothstep(2.,36.,land.y));
	float glow = max(0.,dot(normalize(land-CAMERA_POSITION_WORLD),normalize(vec3(-.54,.16,.84))));
	vec3 evening = vec3(.253,.217,.299) + vec3(.58,.26,.078)*pow(glow,5.);
	base = mix(base,base*vec3(.51,.36,.46)+vec3(.04,.024,.073),dusk);
	air = mix(air,evening,dusk);
	ALBEDO = mix(base,air,clamp(haze,.0,.868));
}
