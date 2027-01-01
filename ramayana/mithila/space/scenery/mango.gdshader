shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// A close lens sees the colour change at the mango shoulder, the stalk
// socket and leaf veins. Keep them fixed to the fruit as it is picked.
uniform float dusk = .0;
varying vec3 point;
varying vec3 normal;
varying flat int kind;

void vertex() {
	point = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	kind = int(floor(COLOR.a*(255./16.)));
}

void fragment() {
	vec3 sun = normalize(vec3(-.364,.743,.561));
	vec3 n = normalize(normal);
	vec3 eye = normalize(CAMERA_POSITION_WORLD-point);
	float key = dot(sun,n);
	float facing = clamp(dot(n,eye),.0,1.);
	vec3 pigment = COLOR.rgb;
	float u = UV.x;
	float v = UV.y;
	vec3 shine = vec3(.0);
	if(kind==6){
		float angle = 6.2832*u;
		float shoulder = smoothstep(.61,.916,v+.029*sin(7.*angle));
		float cheek = smoothstep(-.17,.97,sin(angle+.381)-abs(v-.634));
		float scar = 1.-smoothstep(.016,.058,abs(v-.923));
		vec2 p = UV*vec2(147.,89.);
		vec2 seed = floor(p);
		float fleck = fract(sin(dot(seed, vec2(37.47,41.73)))*743.39);
		float pore = 1.-smoothstep(.0,.142,length(fract(p)-vec2(fleck,fract(fleck*34.71))));
		pigment = mix(pigment,vec3(.986,.319,.073),.597*cheek+.071*scar);
		pigment = mix(pigment,vec3(.523,.667,.13),.527*shoulder);
		pigment += (.034*fleck+.17*pore)*(1.-smoothstep(.153,2.16,length(fwidth(p))));
		float spec = pow(max(.0,dot(n,normalize(eye+sun))),29.);
		shine = vec3(.932,.971,1.)*(.363*spec+.163*pow(1.-facing,3.));
	} else if(kind==8){
		float edge = abs(u-.5);
		float veins = .5+.5*sin(96.7*(v-.263*edge));
		float midrib = 1.-smoothstep(.0,.027,edge);
		key = abs(key);
		pigment *= .92+.147*veins+.051*edge;
		pigment += vec3(.254,.184,.061)*midrib;
		shine = vec3(.102,.141,.089)*smoothstep(.69,1.,key);
	} else {
		pigment *= .927+.122*sin(u*13.611-v*2.083);
	}
	vec3 light = mix(vec3(.47,.476,.432),vec3(1.087,1.03,.911),smoothstep(-.53,.842,key));
	vec3 tone = (pigment*light+shine)*mix(vec3(1.),vec3(.677,.576,.634),dusk);
	ALBEDO = OUTPUT_IS_SRGB?tone:pow(max(tone,vec3(.0)),vec3(2.2));
}
