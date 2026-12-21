shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D hide : source_color,repeat_enable,filter_linear_mipmap;
varying vec3 colour;
varying vec3 reflection;
varying vec3 local_position;

void vertex(){
	vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz);
	vec3 p=VERTEX;
	if(dot(n,eye)<.0)n=-n;
	vec3 sun=normalize(vec3(-.36,.73,.56));
	float relief=smoothstep(-.43,.923,dot(sun,n));
	float metal=step(3.5,UV.x)*(1.-step(4.5,UV.x));
	vec3 pigment=OUTPUT_IS_SRGB?pow(max(COLOR.rgb,vec3(.0)),vec3(.4545)):COLOR.rgb;
	colour=pigment*mix(vec3(.434,.398,.43),vec3(1.113,1.073,.98),relief);
	float ridge=pow(1.-clamp(dot(n,eye),0.,1.),3.);
	float glint=pow(max(0.,dot(n,normalize(sun+eye))),mix(19.,51.,metal));
	reflection=vec3(1.,.778,.442)*(glint*(.053+.462*metal)+ridge*relief*.144);
	local_position=p;
}

void fragment(){
	vec3 p=local_position;
	vec2 q=vec2(p.x+p.z*.603,p.y+.214*p.z);
	float base=texture(hide,q*vec2(7.783,1.673)).r;
	float streak=texture(hide,q*vec2(13.94,2.741)).g;
	float style=UV.x;
	vec3 tint=colour;
	if(style<1.5){
		float ox=sin((p.x+p.y*.379)*193.);
		tint*=.882+.244*base+.071*ox;
	}else if(style<2.5){
		float body=p.y*55.16+.97*sin(p.x*31.+p.z*17.3)+4.72*base+.73*cos(p.z*48.);
		float stripe=smoothstep(.43,.717,cos(body)+.256*sin(body*2.173+p.x*9.31));
		float hair=sin(611.*(p.x+.283*p.y+.334*p.z)+7.*streak);
		float strands=hair*(1.-smoothstep(.8,3.,fwidth(q.x*611.)));
		tint*=mix(vec3(.926,.958,.942),vec3(.327,.329,.372),stripe)*(.81+.59*streak+.132*strands);
	}else if(style<3.5)tint*=.773+.63*base;
	else if(style<4.5)tint*=.92+.364*streak;
	else tint*=.73+.61*base+.41*streak;
	ALBEDO=tint+reflection;
}
