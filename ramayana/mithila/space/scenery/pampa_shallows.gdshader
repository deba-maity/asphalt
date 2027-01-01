shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

// The foot of the slope descends into the river. UV.x follows the
// irregular stone rims. UV.y measures the transition to deeper water.
uniform sampler2D surface : filter_linear_mipmap, repeat_enable;
uniform sampler2D gravel : source_color, filter_linear_mipmap, repeat_enable;
uniform float dusk = .093;
varying vec3 place;

void vertex(){
	place=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float wave=sin(place.x*6.197+place.z*7.357-2.741*TIME);
	VERTEX.y+=.0027*wave*COLOR.r;
}

void fragment(){
	vec2 p=place.xz;
	float t=TIME;
	vec3 a=texture(surface,(p+vec2(-.314,.083)*t)/7.713).rgb-.5;
	vec2 bend=vec2(.817*p.x+.577*p.y,.817*p.y-.577*p.x);
	vec3 b=texture(surface,(bend+a.xy*.117+vec2(.091,-.316)*t)/3.631).rgb-.5;
	vec3 c=texture(surface,(bend*vec2(.277,.692)+a.xy*.163+b.xy*.116)+vec2(-.116,.033)*t).rgb-.5;
	vec2 slope=a.xy*.221+b.xy*.173+c.xy*.208;
	vec3 grit=texture(gravel,p*.824+.186*slope+c.zy*.021).rgb;
	float swash=UV.x-.287+.087*a.x+.091*b.y+.071*c.g;
	float edge=1.-smoothstep(.0,.127,abs(swash));
	float rush=sin(51.7*swash+3.15*a.y-6.141*t);
	float rills=sin(11.3*bend.y+7.41*a.x-1.79*t+6.21*b.x+4.51*c.y);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-place);
	vec3 n=normalize(vec3(slope.x,1.,slope.y+.034*edge*rush));
	vec3 reflection=reflect(-eye,n);
	float root=cos(1.36*p.x+1.61*p.y+4.175*reflection.z)+.584*sin(3.97*p.x+4.629*reflection.x+4.17*a.x);
	float sky=smoothstep(-.973,.353,root)*(.871+.313*a.x);
	vec3 canopy=mix(vec3(.073,.147,.131),vec3(.543,.661,.721),sky);
	float fresnel=.177+.628*pow(1.-clamp(dot(eye,n),.0,1.),2.217);
	vec3 bed=mix(vec3(.372,.314,.194),vec3(.097,.254,.269),.249+.519*COLOR.r);
	bed=mix(bed,vec3(.293,.331,.214),UV.y*.731);
	bed*=.413+.927*grit.g+.467*grit.r;
	float caustic=1.-smoothstep(.0,.14+fwidth(rills),abs(rills));
	bed+=vec3(.227,.167,.097)*caustic*smoothstep(-.051,.383,b.x+c.y);
	vec3 water=mix(bed,canopy,fresnel);
	water*=.737+.263*smoothstep(-.095,.177,swash);
	water*=.724+.276*COLOR.r;
	float sun=pow(max(.0,dot(reflection,normalize(vec3(-.582,.291,.55)))),157.);
	float foam=edge*smoothstep(.071,.936,rush+b.z*.771)*(.211+.37*c.x);
	water+=sun*vec3(.792,.71,.461)+foam*vec3(.681,.781,.757);
	float flash=pow(max(.0,dot(n,normalize(eye+vec3(-.281,.749,-.551)))),139.);
	water+=flash*vec3(.636,.551,.412);
	water*=1.-.47*dusk;
	ALBEDO=OUTPUT_IS_SRGB?water:pow(max(water,vec3(.0)),vec3(2.2));
	ALPHA=.613+.277*smoothstep(-.171,.096,swash)+.09*fresnel-.256*UV.y;
}
