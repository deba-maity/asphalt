// Jaw breadth, nose, face length and brow. Each set of values belongs to
// one background character. Principals and speaking roles keep their fits.
uniform vec4 resident_form = vec4(0.);
uniform float resident = -1.;

float contour_field(vec2 p, vec2 centre, vec2 extent) {
	vec2 d = (p - centre) / extent;
	return exp2(-dot(d,d));
}

vec3 resident_shape(vec3 point, bool woman) {
	vec3 a = point * 1000.;
	vec2 p = vec2(abs(a.x),a.y);
	float front = smoothstep(19.,80.,a.z) * smoothstep(-9.,14.,p.y);
	float sign_x = sign(a.x) * smoothstep(0.,11.,p.x);
	float chin = contour_field(p,vec2(10.,10.),vec2(25.,16.));
	float jaw = contour_field(p,vec2(47.,23.),vec2(19.,28.));
	float cheek = contour_field(p,vec2(45.,58.),vec2(24.,20.));
	float nostril = contour_field(p,vec2(9.,61.),vec2(10.,13.));
	float nose = contour_field(p,vec2(2.,67.),vec2(11.,20.));
	float socket = contour_field(p,vec2(31.,94.),vec2(24.,14.));
	float brow = contour_field(p,vec2(29.,111.),vec2(22.,8.));
	float mouth = contour_field(p,vec2(20.,35.),vec2(15.,10.));
	vec4 f = resident_form;
	vec3 d = vec3(0.);
	d.x = (woman ? -.92 : .55) * jaw + (3.52 * jaw + 1.7 * cheek + 1.46 * chin) * f.x;
	d.x += (1.25 + 1.8 * f.y) * nostril - (woman ? .69 : .42) * mouth;
	d.y = -(1.05 + 2.96 * f.z) * chin - 1.45 * f.z * jaw;
	d.y += (1.34 + .57 * f.w) * mouth * smoothstep(7.,24.,p.x);
	d.y += ((woman ? .028 : .081) * (29.-p.x) + 1.26 * f.w) * brow;
	d.z = (2.1 * f.x + 1.) * cheek + 1.8 * f.z * chin;
	d.z += ((woman ? 2.65 : .0) + 2.2 * f.y) * nose;
	// Carry the lids, lashes and cornea in the same field. The lower lid
	// comes up slightly and the outside corner softens under the brow.
	float narrow = woman ? .166 : .036;
	d.x += (f.w * 1.02 - (woman ? .089 : .026) * (p.x-31.)) * socket;
	d.y += (-(narrow + .044 * f.w) * (p.y-94.) - (woman ? .101 : .013) * (p.x-31.)) * socket;
	d.x *= sign_x;
	return point + .001 * front * d;
}

// Warm reflected light at the cheek, a softer mouth and a dark lash line.
// Work in millimetres so the mask remains attached through turns and blinks.
vec3 resident_pigment(vec3 c, vec3 point, bool woman) {
	vec2 p = vec2(abs(point.x),point.y) * 1000.;
	float front = smoothstep(.047,.094,point.z) * smoothstep(.009,.029,point.y);
	float cheek = contour_field(p,vec2(41.,67.),vec2(27.,21.));
	float lip = contour_field(p,vec2(9.,34.),vec2(19.,8.));
	float socket = contour_field(p,vec2(32.,93.),vec2(24.,14.));
	float lit = smoothstep(.065,.38,c.r);
	float bridge = contour_field(p,vec2(2.,73.),vec2(6.,24.));
	float tip = contour_field(p,vec2(10.,59.),vec2(9.,6.));
	vec3 colour = c * (1. + lit * (.081 * bridge - .11 * tip - .096 * socket));
	colour += vec3(.064,.033,.021) * cheek * lit;
	if (woman) {
		float brow = contour_field(p,vec2(21.,108.),vec2(25.,13.));
		float blush = contour_field(p,vec2(52.,56.),vec2(19.,26.));
		colour *= vec3(1.028,1.021,.997) + vec3(.056,-.041,-.035) * blush;
		colour += vec3(.084,.063,.048) * brow * lit;
		colour *= 1. + vec3(-.037,-.052,-.028) * lip;
		float lower = contour_field(p,vec2(28.,39.),vec2(22.,21.));
		colour += vec3(.048,.039,.036) * lower * lit;
	} else {
		float beard = contour_field(p,vec2(42.,29.),vec2(22.,22.));
		float root = 13. + .011 * min(p.x*p.x,2581.);
		float stubble = (1.-smoothstep(root-8.,root+7.,p.y)) * smoothstep(.28,.77,resident);
		colour *= 1. - .09 * beard * resident - .31*stubble;
		colour *= 1. - vec3(.049,.011,.013) * lip;
	}
	return mix(c,colour,front);
}
