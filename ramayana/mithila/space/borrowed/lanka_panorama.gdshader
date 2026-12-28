shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float ember = 0.;
varying vec3 ray;
void vertex() {
	ray=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-CAMERA_POSITION_WORLD;
}
void fragment() {
	vec3 d=normalize(ray);
	// Architecture is geometry in the street set. Only the sky and the
	// glow of distant fires belong on this sphere.
	float band=smoothstep(-.08,.61,d.y);
	vec3 sky=mix(vec3(.248,.237,.335),vec3(.037,.049,.126),band);
	vec3 moon=normalize(vec3(-.48,.41,-.77));
	float halo=max(0.,dot(moon,d));
	sky+=vec3(.462,.58,.795)*(.32*pow(halo,71.)+smoothstep(.99912,.99938,halo));
	vec2 p=d.xz/max(.17,d.y);
	float clouds=.56*sin(1.92*p.x+2.82*p.y)+.38*sin(2.67*p.x-5.16*p.y)+.25*cos(7.71*p.y);
	sky=mix(sky,vec3(.265,.254,.36),.41*smoothstep(.22,1.19,clouds)*smoothstep(.04,.21,d.y));
	vec3 glow=vec3(.42,.155,.07)*(1.-smoothstep(-.19,.397,d.y));
	ALBEDO=sky+glow*ember;
}
