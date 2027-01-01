shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled;

// The fold over the beam is static. Silk moves most at its loose edge,
// while the little flap draped behind the timber stays clear of it.
uniform float dusk = .0;
varying vec3 dye;
varying vec3 radiance;
varying float flash;
varying float fog;

void vertex(){
	float drop = smoothstep(.111,1.,UV.y);
	float u = UV.x;
	float phase = MODEL_MATRIX[3].z*.552+VERTEX.x*.656;
	float wave = sin(phase+TIME*1.371+drop*4.893)+.346*sin(phase*3.462-TIME*.831+u*4.96);
	float breeze = wave*drop*drop;
	VERTEX.z += .128*breeze;
	VERTEX.x += .031*drop*sin(phase+TIME*.691);
	VERTEX.y += .031*abs(breeze);
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 eye = normalize(CAMERA_POSITION_WORLD-p);
	vec3 n = normalize(MODEL_NORMAL_MATRIX*(NORMAL+vec3(.121*breeze,-.086*breeze,.0)));
	if(dot(eye,n)<.0)n = -n;
	vec3 sun = normalize(vec3(-.364,.743,.561));
	float angle = dot(n,sun);
	float day = smoothstep(-.382,.94,angle);
	vec3 light = mix(vec3(.507,.483,.498),vec3(1.183,1.123,.974),day);
	light += vec3(.413,.319,.289)*max(.0,-angle);
	radiance = light*mix(vec3(1.),vec3(.423,.376,.51),dusk);
	radiance *= .77+.23*smoothstep(.211,.95,p.y);
	dye = COLOR.rgb;
	flash = pow(max(.0,dot(n,normalize(eye+sun))),22.);
	fog = smoothstep(17.,74.,distance(p,CAMERA_POSITION_WORLD));
}

float strip(float x,float width,float blur){
	return 1.-smoothstep(max(.0,width-blur),width+blur,abs(x));
}

void fragment(){
	// Woven lozenges fade towards the mean thread colour at a distance.
	vec2 q = UV;
	vec2 px = max(vec2(.00031),.841*fwidth(q));
	float edge = min(q.x,1.-q.x);
	float hem = min(edge,.67*(1.-q.y));
	float bars = max(strip(hem-.024,.012,px.x),strip(hem-.086,.006,px.x));
	vec2 band = abs(fract(q*vec2(17.,27.)+.5)-.5);
	float motif = strip(band.x+band.y-.319,.119,.021+8.*px.x);
	float row = strip(abs(hem-.057),.02,px.x);
	float gold = max(bars,motif*row);
	vec2 ikat = q*vec2(7.,12.);
	ikat.x += .5*floor(ikat.y);
	vec2 petal = abs(fract(ikat)-.5);
	float side = .943*petal.x+.781*petal.y;
	float centre = max(strip(side-.246,.051,px.x*4.7),strip(side,.111,px.x*5.));
	float print_mask = centre*smoothstep(.067,.121,hem)*(1.-smoothstep(.008,.033,px.x));
	gold = max(gold,.686*print_mask);
	vec3 silk = dye*(.78+.249*smoothstep(.016,.116,hem));
	vec3 colour = mix(silk,vec3(1.,.784,.343),gold);
	float shimmer = (.067+.339*gold)*flash;
	vec3 out_colour = colour*radiance+vec3(1.,.871,.683)*shimmer;
	ALBEDO = mix(out_colour,vec3(.416,.522,.581),fog*.781);
}
