shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// Retain the chital's dark eye rims, muzzle and individual painted spots.
// The coat's unnatural backlight persists on the protected side of a tree.
uniform float reveal=0.;
varying vec3 lit;
varying vec3 world;

void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-world);
	vec3 light=normalize(vec3(-.52,.78,.52));
	float fur=smoothstep(.092,.421,COLOR.r);
	float spots=smoothstep(.475,.84,COLOR.g);
	float edge=pow(1.-clamp(abs(dot(n,eye)),.0,1.),2.);
	float key=.51+.57*smoothstep(-.72,.84,dot(light,n));
	float glint=pow(max(.0,dot(n,normalize(light+eye))),32.);
	vec3 gold=mix(vec3(.93,.46,.075),vec3(1.,.933,.744),spots);
	lit=mix(COLOR.rgb,gold,fur*.86)*key;
	lit+=vec3(1.,.82,.349)*(edge*.336+.58*glint+.102)*fur;
}

void fragment(){
	vec3 colour=lit+reveal*vec3(1.,.649,.16);
	if (reveal>0. && fract(sin(dot(floor(world*103.),vec3(21.27,74.39,36.49)))*5843.13)<reveal) discard;
	ALBEDO=OUTPUT_IS_SRGB?colour:pow(max(colour,vec3(.0)),vec3(2.2));
}
