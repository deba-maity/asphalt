shader_type spatial;
render_mode unshaded,cull_disabled;
#include "res://mithila/space/promise/lamplight.gdshaderinc"

// Far petals use the same opaque surface as the jasmine at the centre
// of the close-up. Wrap light through the thin petal from either side.
varying vec3 flower_glow;
varying vec3 edge_glow;

void vertex() {
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-p);
	vec3 light=normalize(vec3(-.46,.72,.55));
	float key=dot(n,light);
	vec3 sky=mix(vec3(.53,.44,.371),vec3(.681,.737,.856),.5+.5*n.y);
	float ambient=smoothstep(-.73,.87,key);
	float wax=pow(max(0.,dot(normalize(light+eye),n)),11.);
	float edge=pow(max(0.,1.-abs(dot(n,eye))),2.);
	vec3 colour=COLOR.rgb;
	float petal=smoothstep(.18,.41,colour.r);
	float ivory=smoothstep(.31,.63,colour.b);
	vec3 day=sky+vec3(.501,.395,.297)*ambient;
	vec3 fire=mix(vec3(.972,.82,.712),vec3(.974,.936,.892),ivory);
	vec3 twilight=vec3(1.);
	if(sunset>.001)twilight=lit_at_dusk(p,n,eye,TIME,.07);
	vec3 surface=mix(day,fire*twilight*1.16,sunset);
	vec3 through=vec3(.18,.097,.024)*max(.0,-key)*petal;
	flower_glow=colour*(surface+through);
	edge_glow=mix(vec3(1.,.77,.48),vec3(1.,.88,.732),ivory)*(.044*wax+.077*edge)*petal;
}

void fragment() {
	ALBEDO=flower_glow*(FRONT_FACING?1.:.791)+edge_glow;
}
