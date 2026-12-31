shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, depth_draw_never;

uniform sampler2D turbulence : filter_linear_mipmap, repeat_enable;
uniform float evening = 0.;
varying vec3 point;
varying float soft;

// The haze has broad moving lobes even after the texture reaches its
// smallest mip. Keep all the lobes of one cloud in the same local space.
float seed(vec2 cell) {
	vec3 h=fract(cell.xyx*vec3(.1031,.1137,.1497));
	h+=dot(h,h.yzx+23.13);
	return fract((h.x+h.y)*h.z);
}

float wisp(vec2 p) {
	vec2 cell=floor(p);
	vec2 t=fract(p);
	t=t*t*(3.-2.*t);
	float a=mix(seed(cell),seed(cell+vec2(1.,.0)),t.x);
	float b=mix(seed(cell+vec2(.0,1.)),seed(cell+vec2(1.,1.)),t.x);
	return mix(a,b,t.y);
}

void vertex() {
	point = VERTEX;
	// Fade before the camera enters the volume as a bank passes overhead.
	soft = smoothstep(.74,3.8,length((MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz));
}

void fragment() {
	vec2 st = vec2(point.x+point.z*.524,point.y*.43+point.z*.157);
	vec2 drift = vec2(.013,.004)*TIME;
	float body = texture(turbulence,st*.69-drift).g;
	float detail = texture(turbulence,st*2.38+drift).r;
	float billow=wisp(st*6.47-drift*4.);
	float shred=wisp(st*17.47+billow*1.026+drift*3.);
	float noise=clamp((body+.64*detail-.969)*2.13+1.087*(billow-.51)+.728*(shred-.5),-.79,.72);
	float light = smoothstep(-.76,1.53,point.y+.123*point.x+.913*noise);
	float rim = max(.0,dot(normalize(NORMAL),normalize(VIEW)));
	float feather = smoothstep(.041,1.083,rim+.77*noise);
	vec3 shade = mix(vec3(.427,.507,.628),vec3(.137,.157,.238),evening);
	vec3 crest = mix(vec3(.991,.963,.873),vec3(.711,.524,.552),evening);
	ALBEDO = mix(shade,crest,light);
	ALPHA = feather * soft * clamp(.534+.381*noise,.163,.84);
}
