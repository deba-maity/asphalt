shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D stone : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 watcher;
uniform float age=0.;
uniform float sonar=-1.;
uniform float exit_z=-41.;
uniform bool stream=false;
varying vec3 pos;
varying vec3 pigment;
varying vec3 eye;

void vertex() {
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	pigment=COLOR.rgb;
	eye=CAMERA_POSITION_WORLD-pos;
}

void fragment() {
	vec3 sight=normalize(eye);
	vec3 n=normalize(cross(dFdx(pos),dFdy(pos))+vec3(.000001));
	n=faceforward(n,-sight,n);
	vec3 axes=n*n;
	vec3 q=pos*vec3(.612,.473,.612);
	vec3 rock=texture(stone,q.zy).rgb*axes.x+texture(stone,q.xz).rgb*axes.y+texture(stone,q.xy).rgb*axes.z;
	float grit=texture(stone,pos.xz*.157+pos.y*vec2(.223,.197)).r;
	float grain=clamp(2.17*dot(rock,vec3(.51,.32,.17))+.343*grit-.477,.05,.92);
	float fold=sin(dot(pos,vec3(1.716,.672,1.821))+2.47*grain);
	float strata=sin(dot(pos,vec3(5.9,9.36,4.67))+fold*4.31+grit*9.83);
	float seam=sin(26.*q.y+grain*5.916+pos.x*1.12+.538*pos.z+strata*.83+4.817*fold);
	float wet=smoothstep(.263,.563,grain+.081*seam);
	vec3 ray=watcher-pos;
	float d=length(ray);
	float pool=1.-smoothstep(2.71,11.9,d);
	float ripple=sonar<0. ? 0. : 1.-smoothstep(.03,.47,abs(d-sonar));
	float warm=1.-smoothstep(.0,8.8,pos.z-exit_z);
	vec3 lantern=normalize(ray+vec3(.0,.39,.0));
	float falloff=max(.0,dot(n,lantern));
	float rim=pow(1.-clamp(dot(n,sight),.0,1.),3.);
	float lead=pow(max(.0,dot(n,normalize(sight+lantern))),15.);
	vec3 bounce=vec3(.094,.16,.236)*(.562+.438*n.y);
	vec3 fill=bounce+vec3(.39,.518,.584)*pool*(.26+.743*falloff);
	vec3 tint=pigment*fill*(.486+1.02*grain+.091*seam);
	tint+=vec3(.157,.284,.314)*pool*(.73*rim+.79*lead)*(.197+.81*wet);
	float ore=smoothstep(.891,.993,seam)*smoothstep(.19,.953,strata)*(.13+.87*pool);
	float level=smoothstep(.54,.89,abs(n.y));
	tint*=.986+(.118*strata+.087*fold)*(1.-.884*level);
	tint+=vec3(.123,.078,.031)*ore*(1.-level);
	tint+=vec3(.427,.23,.096)*pool*falloff*grain;
	tint+=vec3(.656,.314,.087)*warm*(.394+grain);
	if (stream) {
		vec2 flow=pos.xz*vec2(.37,.24);
		vec2 a=texture(stone,flow+vec2(.013,.089)*age).rg;
		vec2 b=texture(stone,flow*2.13-vec2(.073,.141)*age+a*.387).gb;
		vec2 wave=(a+b-.748)*1.456;
		float pull=sin(dot(pos.xz,vec2(1.372,2.714))+age*1.887+wave.y*8.13);
		float surge=cos(dot(pos.xz,vec2(.411,-.973))+.54*pull+wave.x*7.3-age);
		wave+=.132*sin(3.12*pos.xz+wave.yx*7.23+age*vec2(.617,-1.727)+pull+1.83*surge);
		vec3 surface=normalize(vec3(wave.x*.473,1.,wave.y*.814));
		float streak=pow(max(.0,dot(surface,normalize(sight+vec3(.27,.772,-.72)))),38.);
		vec2 foam=texture(stone,pos.xz*vec2(.71,1.184)+.317*wave+age*vec2(.07,.141)).rg;
		float wake=sin(7.82*pos.x+4.138*pos.z+age*3.14+19.981*foam.r);
		float swash=sin(13.112*pos.z+22.18*foam.g+3.2*wave.x+2.8*wake);
		vec3 water=mix(vec3(.019,.073,.104),vec3(.094,.393,.432),clamp(.54+wave.y,.0,1.));
		tint=water*(.547+.53*pool)+vec3(.322,.598,.621)*(.84*streak+.41*rim);
		tint+=smoothstep(.761,1.,swash)*smoothstep(-.135,.356,wave.x)*vec3(.059,.105,.121)*smoothstep(-.088,.916,wake);
		tint+=vec3(.63,.376,.143)*warm;
	}
	tint+=vec3(.177,.672,.732)*ripple;
	ALBEDO=OUTPUT_IS_SRGB?tint:pow(max(tint,vec3(.001)),vec3(2.2));
}
