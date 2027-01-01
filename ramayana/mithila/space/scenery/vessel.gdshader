shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// A travelling pavilion. The floor pattern, hammered gold, brocade and
// canopy fabric are measured on the vessel, independent of its location.
uniform sampler2D silk : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D timber : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D stone : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D carving : source_color, filter_linear_mipmap, repeat_enable;
uniform float dusk = 0.;
uniform vec3 pavilion = vec3(0.,0.,0.);
varying vec3 local;
varying vec3 slope;
varying vec3 face;
varying vec3 sight;
varying flat int coat;

void vertex(){
	coat=int(floor(COLOR.a*(255./16.)));
	local=VERTEX;
	if(coat==6){
		// The inner end of the pennant is tied to its staff.
		float wave=TIME*2.63+UV.x*5.821+local.x*.617;
		VERTEX.x+=UV.x*UV.x*(.129*sin(wave)+.076*cos(wave*1.891));
		VERTEX.y+=UV.x*.084*cos(wave*.763);
	}else if(coat==7){
		float curl=smoothstep(.636,.982,UV.y);
		VERTEX.x+=curl*.062*sin(2.317*TIME+6.824*UV.x+local.z);
	}
	slope=MODEL_NORMAL_MATRIX*NORMAL;
	sight=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face=abs(NORMAL);
}

float brocade(vec2 uv){
	vec2 p=abs(fract(uv)-.5)*2.;
	float curve=length(p*vec2(.86,1.36));
	float spacing=length(fwidth(uv));
	float lines=1.-smoothstep(.029,.06+spacing,abs(curve-.536));
	float seed=1.-smoothstep(.137,.234+spacing,curve);
	float braid=1.-smoothstep(.017,.064+spacing,abs(p.x+p.y-1.482));
	return (lines+.653*seed+braid*.614)*(1.-smoothstep(.21,.51,spacing));
}

void fragment(){
	vec3 n=normalize(slope);
	vec3 eye=normalize(sight);
	if(dot(n,eye)<.0)n=-n;
	vec2 plane=face.y>.689 ? local.xz : (face.z>face.x ? local.xy : local.zy);
	float grain=texture(stone,plane*1.131).r-.47;
	float thread=texture(silk,plane*vec2(.587,.871)).r-.531;
	vec3 dye=COLOR.rgb;
	vec3 brass=vec3(.974,.693,.318);
	float polish=.0;
	if(coat==0){
		dye*=.977+.557*grain;
		polish=.084;
	}else if(coat==1){
		dye*=texture(carving,UV).rgb*1.223;
	}else if(coat==3){
		dye*=texture(timber,plane*vec2(.51,.913)).rgb*1.621;
	}else if(coat==4){
		dye*=.916+.583*grain;
		polish=.914;
	}else if(coat==5){
		float scallop=brocade(plane*vec2(3.27,3.11));
		dye*=.824+.586*thread+.446*grain;
		dye=mix(dye,brass,.226*scallop);
		polish=.219;
	}else if(coat==6 || coat==7){
		vec2 edge=min(UV,1.-UV);
		float seam=min(edge.x,edge.y);
		float hem=1.-smoothstep(.018,.041+fwidth(seam),abs(seam-.049));
		float fleck=brocade(UV*vec2(4.2,8.7));
		dye*=.934+.816*thread;
		dye=mix(dye,brass,.779*hem+.134*fleck);
	}else if(coat==8){
		float floor_cover=1.-smoothstep(.034,.086,abs(local.y-.026));
		float radius=length(plane);
		float field=brocade(plane*vec2(2.89,3.173));
		float spacing=min(3.481-abs(plane.x),4.471-abs(plane.y));
		float frame=1.-smoothstep(.14,.199+fwidth(spacing),abs(spacing-.231));
		float ribbon=1.-smoothstep(.008,.018+fwidth(radius),abs(spacing-.487));
		float border=floor_cover*(frame+ribbon);
		float inner=1.-smoothstep(1.46,1.594,radius);
		dye*=.868+.716*thread;
		dye=mix(dye,vec3(.087,.201,.212),.743*inner*floor_cover);
		dye=mix(dye,brass,.293*field+.219*border);
		polish=.117*field;
	}
	vec3 light=normalize(vec3(-.481,mix(.79,.451,dusk),.623));
	float direct=smoothstep(-.526,.936,dot(n,light));
	vec3 sky=mix(vec3(.512,.533,.644),vec3(1.172,1.048,.893),direct);
	vec3 late=mix(vec3(.327,.331,.494),vec3(.981,.673,.481),direct);
	vec3 lit=dye*mix(sky,late,dusk);
	if(coat==9){
		float pulse=.978+.014*sin(5.723*TIME+local.x)+.012*sin(8.641*TIME+local.z);
		lit=dye*pulse*1.27+brass*.166;
	}else if(polish>.0){
		float edge=pow(1.-clamp(abs(dot(n,eye)),.0,1.),3.);
		float shine=max(.0,dot(n,normalize(eye+light)));
		float gloss=.473*pow(shine,29.)+.271*pow(shine,89.);
		vec3 colour=coat==4?brass:vec3(.963,.932,.857);
		lit+=colour*polish*(gloss+.227*edge+.138*direct);
	}
	float fore=smoothstep(3.81,4.713,local.z);
	lit+=brass*.149*fore*(.419+dusk)*(1.-smoothstep(.07,.411,abs(abs(local.x)-1.536)));
	if(pavilion.z>.0){
		lit*=mix(vec3(.823,.829,.851),vec3(.936,.912,.893),smoothstep(.34,.91,grain+.563));
		vec2 delta=local.xz-pavilion.xy;
		vec2 hull=abs(delta)-vec2(3.879,4.746);
		vec2 stair=abs(delta-vec2(.0,5.611))-vec2(1.124,.843);
		float gap=min(length(max(hull,vec2(.0))),length(max(stair,vec2(.0))));
		float penumbra=mix(1.973,.971,pavilion.z);
		lit*=1.-.724*pavilion.z*(1.-smoothstep(.0,penumbra,gap));
	}
	ALBEDO=mix(lit,vec3(.551,.622,.67),.316*smoothstep(23.,79.,length(sight)));
}
