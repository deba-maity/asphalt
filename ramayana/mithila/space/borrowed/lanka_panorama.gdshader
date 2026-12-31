shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://mithila/space/skylight.gdshaderinc"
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
	vec3 clouds=cloud_light(normalize(d+vec3(.0,.092,.0)),1.,.27);
	float cover=smoothstep(.036,.31,d.y)*(1.-smoothstep(.94,.998,halo));
	sky=mix(sky,clouds*vec3(.611,.731,1.14),.631*cover);
	vec3 glow=vec3(.42,.155,.07)*(1.-smoothstep(-.19,.397,d.y));
	ALBEDO=sky+glow*ember;
}
