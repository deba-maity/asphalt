shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

// The seven mouths, water inside the reed, falling stream and bowl
// surfaces share one material. Follow the same tilt as the moving wood.
uniform float lean = 0.;
uniform float level = .1117;
uniform float dusk = 0.;
uniform sampler2D water : filter_linear_mipmap, repeat_enable;
uniform vec3 outlet = vec3(.725,.603,-.734);
varying vec3 sight;
varying vec3 normal_view;

void vertex(){
	float flow_time=TIME;
	float u=UV.y;
	float phase=COLOR.r;
	if(phase<.25){
		float i=floor(COLOR.g*7.)-3.;
		float x=i*.197;
		float dx=x*(cos(lean)-1.)-.075*sin(lean);
		float dy=x*sin(lean)+.075*(cos(lean)-1.);
		VERTEX.xy+=vec2(dx*u,dy*u*u);
		VERTEX.x+=sin(18.71*u-6.436*flow_time+11.63*UV.x)*(.001+.0033*u);
	} else if(phase<.5){
		VERTEX.y+=.0039*sin(9.1*UV.x-4.376*flow_time+3.761*UV.y);
	} else if(phase<.75){
		float side=sign(outlet.x);
		VERTEX.x=side*VERTEX.x+(outlet.x-side*.725)*(1.-u);
		VERTEX.y+=(outlet.y-.603)*(1.-u*u)+(level-.218)*u*u;
		VERTEX.z+=.0074*sin(31.77*u+5.22*UV.x-11.497*flow_time)*u;
	}
	sight=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_view=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

void fragment(){
	float flow_time=TIME;
	float p=COLOR.r;
	bool surface=(p>.25 && p<.5)||p>.75;
	vec3 n=normalize(normal_view);
	vec3 eye=normalize(sight);
	float bead=sin(6.283*UV.x+14.714*UV.y-10.361*flow_time+COLOR.g*4.31);
	float secondary=sin(11.994*UV.y+7.831*UV.x+bead*.63+flow_time*7.831);
	float edge=pow(1.-clamp(abs(dot(n,eye)),.0,1.),1.65);
	float ripple=.0;
	vec2 drift=surface?vec2(.073,.114):vec2(.033,-.763);
	vec2 detail=texture(water,UV*(surface?.73:.39)+drift*flow_time).rg-.5;
	if(surface){
		float ring=length(UV);
		if(p<.5)ring=length(vec2(fract(7.415*UV.x+.29)-.5,UV.y-.5));
		ripple=cos(17.43*ring-9.611*flow_time+.817*bead+5.71*detail.x);
		n=normalize(n+vec3(.17*bead,.0,.141*secondary));
	}
	n=normalize(n+vec3(detail,.791*detail.x));
	float spec=pow(abs(dot(n,normalize(eye+vec3(-.372,.681,-.271)))),21.);
	float glint=smoothstep(.543,.97,.651*bead+.149*secondary+1.648*detail.y+.27*ripple);
	vec3 tone=mix(vec3(.141,.296,.284),vec3(.587,.816,.806),.572+.12*bead+.11*secondary+.56*detail.x);
	if(surface)tone=mix(tone,vec3(.19,.319,.226),.396+.153*ripple);
	else tone+=vec3(.147,.186,.193)*edge;
	tone+=(glint*.38+.686*spec)*vec3(.861,.996,.934);
	tone*=mix(vec3(1.),vec3(.519,.612,.721),dusk);
	ALBEDO=OUTPUT_IS_SRGB?tone:pow(max(tone,vec3(.0)),vec3(2.2));
	ALPHA=surface?.94:clamp(.41+.397*edge+.239*glint,.24,.91);
}
