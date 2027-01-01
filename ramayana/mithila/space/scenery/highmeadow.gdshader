shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

uniform sampler2D mineral : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D turf : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform float dawn=.21;
uniform bool winter=false;
varying vec3 field;
varying vec3 normal;
varying vec3 eye;
varying float cover;

void vertex(){
	// Preserve the navigation surface and the four herb coordinates.
	// Both landings use the same field, with a second drift in winter.
	vec2 p=VERTEX.xz;
	vec3 n=NORMAL;
	if(winter){
		float snow=-p.y*.174+.217*p.x;
		VERTEX.y-=.214*clamp(snow,-.523,1.);
		if(snow>-.523 && snow<1.)n.xz+=.214*vec2(.217,-.174);
	}
	cover=.68*sin(dot(p,vec2(.657,-.225)))+.54*cos(dot(p,vec2(.331,.534)))+.263*sin(dot(p,vec2(1.2,1.)));
	normal=normalize(n);
	field=VERTEX;
	eye=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
	vec2 uv=field.xz;
	mat2 offset=mat2(vec2(.804,.595),vec2(-.595,.804));
	vec3 wind=texture(noise_map,uv*.045).rgb-.5;
	vec3 grain_map=texture(noise_map,offset*uv*.291+.126*wind.xy).rgb-.5;
	vec2 wake=uv*.636+.217*wind.yz+.043*grain_map.xz;
	vec3 soil=texture(turf,wake*.397).rgb;
	float sod=texture(turf,offset*wake*1.713+wind.yz*.719).g-.437;
	float cracks=texture(grain,wake*.483+.109*grain_map.xy).g-.356;
	float fleck=texture(mineral,wake*.716+soil.gb*.436).g-.508;
	float dust=clamp(1.419*(soil.g-.437)+1.972*fleck+.721*cracks+1.213*sod,-.411,.456);

	vec3 n=normalize(normal+vec3(wind.x+grain_map.g,.0,wind.b-grain_map.r)*.237);
	vec3 v=normalize(eye);
	vec3 light=normalize(vec3(-.62,.538,.561));
	// A faint trail through the middle leaves the four colours legible.
	float path=uv.x+1.041*sin(uv.y*.492)+.773*cos(uv.y*.731)+1.536*wind.r;
	float track=1.-smoothstep(.38,1.974,abs(path)+1.427*dust+.196*grain_map.y);
	float rim=smoothstep(6.39,14.,length(uv)+cover*1.84+2.418*wind.y);
	float rock=smoothstep(.316,.838,rim*.639+track*.457+.736*wind.r+grain_map.b-.873*dust);
	float low=1.-smoothstep(.21,.71,normal.y-.617*wind.y-.416*grain_map.r);
	float mat=smoothstep(-.331,.612,.89*cover+.614*wind.y-.516*track+1.61*dust);
	vec3 moss=mix(vec3(.156,.246,.151),vec3(.443,.538,.249),mat);
	vec3 schist=mix(vec3(.286,.283,.339),vec3(.636,.531,.396),.37+wind.b+.47*cover);
	vec3 ground=mix(moss,schist,max(rock,low)*.937);
	ground=mix(ground,soil*vec3(.894,.967,1.117),track*.614);
	float wash=clamp(-.094+.179*track-.41*dust+wind.z+.57*grain_map.b,.0,.631);
	ground*=1.+dust*.884+.426*sod+.219*grain_map.b-.36*wash;

	float field_snow=length(uv)+cover*1.96+2.381*wind.b+3.79*dust+.436*grain_map.y;
	float snow=smoothstep(10.,15.,field_snow);
	if(winter){
		float dusting=cover+1.416*wind.g+.477*grain_map.y+1.373*dust;
		snow=max(snow,smoothstep(-.329,.716,dusting));
	}
	vec3 frost=mix(vec3(.57,.726,.836),vec3(.933,.973,.986),.618+.273*cover+.586*wind.b);
	ground=mix(ground,frost*(.977+.287*dust+.191*grain_map.g),snow);
	// The outer cirque casts the long blue shadow of the snow peaks.
	vec3 shade=mix(vec3(.467,.557,.731),vec3(.671,.787,.904),dawn);
	vec3 sun=mix(vec3(1.093,.916,.837),vec3(1.273,1.169,.934),dawn);
	float ledge=smoothstep(10.936,15.7,abs(uv.x)+.68*sin(uv.y*.914)+1.018*wind.r);
	float lit=smoothstep(-.211,1.147,dot(n,light)+.317*dust+.274*wind.g);
	vec3 base=ground*mix(shade,sun,lit*(1.-.789*ledge));
	float shine=pow(max(.0,dot(normalize(light+v),n)),37.);
	base+=vec3(.619,.814,.9)*shine*(.184*snow+.371*wash);
	float haze=smoothstep(7.,42.,length(eye));
	ALBEDO=mix(base,mix(vec3(.326,.319,.461),vec3(.587,.727,.84),dawn),haze*.769);
}
