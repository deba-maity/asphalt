shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

uniform float seconds = 0.;
uniform float dusk = 0.;
varying float highlight;

void vertex() {
	// Spindrift crests just as Samudra surfaces. It subsides into the
	// four low rings travelling out along the water under his feet.
	float u=fract(seconds/COLOR.b+COLOR.r);
	float rush=smoothstep(.09,.71,seconds)*(1.-smoothstep(1.03,2.831,seconds));
	float height=(.083+.581*rush)*COLOR.g;
	float drop=4.*u*(1.-u);
	float scale=drop*(.432+.793*rush);
	float distance_out=.451+1.381*u*COLOR.g+.357*COLOR.r;
	vec3 p=vec3(UV.x*distance_out,.024+height*drop,UV.y*distance_out);
	VERTEX*=scale;
	VERTEX.y*=1.+abs(2.*u-1.)*.729;
	VERTEX+=p;
	highlight=.367+.528*COLOR.g+.213*NORMAL.y;
}

void fragment() {
	ALBEDO=highlight*mix(vec3(.827,1.046,1.139),vec3(.461,.547,.741),dusk);
}
