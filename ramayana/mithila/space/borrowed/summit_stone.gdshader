shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// Two existing textures sampled in local coordinates. The same stone moves
// with the flight strips, without a pattern sliding over the mountains.
uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D scree : source_color, filter_linear_mipmap, repeat_enable;
uniform float dawn=0.;
varying vec3 local;
varying vec3 normal;
varying vec3 eye;

void vertex(){
	local=VERTEX;
	normal=MODEL_NORMAL_MATRIX*NORMAL;
	eye=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
	vec3 v=normalize(eye);
	vec3 n=normalize(normal+vec3(.00001));
	vec3 face=normalize(cross(dFdx(eye),dFdy(eye))+vec3(.0000001));
	n=normalize(mix(n*sign(dot(n,v)),face*sign(dot(face,v)),.68));
	vec2 uv=local.xz+local.y*vec2(.714,-.539);
	vec2 cut=vec2(local.x*.77-local.z*.64,local.y+.37*local.x+.14*local.z);
	vec3 scale=texture(scree,uv*.073).rgb;
	vec3 silt=texture(scree,cut*vec2(.212,.587)+scale.gb*.197).rgb;
	float ribs=texture(grain,cut*vec2(.092,.045)+silt.gb*.089).g;
	float coarse=texture(grain,uv*vec2(.131,.063)+scale.rg*.198).r;
	float grit=texture(grain,uv*.816).r;
	float crack=1.-smoothstep(.131,.353,ribs+.41*(silt.g-.437));
	float grain_light=clamp((coarse-.483)*1.19+(silt.g-.434)*1.81+(grit-.48)*.85,-.46,.41);
	float steep=1.-smoothstep(.14,.88,n.y);
	vec3 shade=mix(vec3(.422,.504,.664),vec3(.511,.684,.797),dawn);
	vec3 sun=mix(vec3(1.04,.738,.504),vec3(1.,.89,.705),dawn);
	vec3 key=normalize(vec3(-.611,.452,.636));
	float diffuse=smoothstep(-.13,1.,dot(n,key)+grain_light*.36);
	float white=smoothstep(.553,.831,min(COLOR.b,COLOR.g));
	float copper=smoothstep(.076,.359,COLOR.r-COLOR.b);
	vec3 mineral=COLOR.rgb;
	// Pigment slot zero is reserved for the imported mountain faces here.
	// The moving shelves and plants carry opaque vertex colours.
	if (COLOR.a < .1) {
		float slope=clamp(n.y,.0,1.);
		float strata=sin(local.y*6.7+dot(local.xz,vec2(.268,.473))+ribs*7.7+coarse*2.4);
		float snow=smoothstep(.36,.81,slope+.34*white+.83*(coarse-.47)+.59*(silt.g-.43));
		snow*=1.-smoothstep(.03,.17,COLOR.r-COLOR.b);
		vec3 stone=mix(vec3(.32,.31,.39),mineral,.62-.26*white);
		stone*=.951+.096*strata-.201*crack;
		mineral=mix(stone,mix(vec3(.48,.731,.87),vec3(.946,.987,1.),slope),snow);
		mineral+=vec3(.326,.181,.042)*copper*(.58+.42*strata);
		white=snow;
	}
	vec3 body=mineral*(1.+grain_light*(1.14-.65*white));
	body*=mix(vec3(1.),vec3(.93,.941,.96),steep);
	body*=1.-steep*.54*crack*(1.-white);
	body*=shade*(.76+.22*n.y)+sun*(.061+.657*diffuse);
	body*=1.-.14*white;
	vec3 sheen=normalize(key+v);
	float shine=pow(max(.0,dot(n,sheen)),18.);
	body+=sun*(.19*white+.27*copper)*shine;
	float distance_to_eye=length(eye);
	float low=1.-smoothstep(-17.,.0,local.y);
	float haze=.84*smoothstep(4.,59.,distance_to_eye)+.63*low*smoothstep(8.,27.,distance_to_eye);
	vec3 air=mix(vec3(.23,.319,.461),vec3(.607,.706,.759),dawn);
	air+=vec3(.107,.069,.046)*pow(max(0.,dot(-v,key)),4.);
	ALBEDO=mix(body,air,min(.95,haze));
}
