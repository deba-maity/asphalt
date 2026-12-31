shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// World-space wave fronts pass underneath the player. The projected shadow
// is also Simhika's way to the traveller. It is never a separate HUD cursor.
uniform float distance_run = 0.;
uniform float clock = 0.;
uniform float evening = 0.;
uniform sampler2D foam_map : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 shade = vec3(0.,0.,0.);
uniform vec3 pull = vec3(0.,0.,0.);
uniform vec2 island = vec2(0.,60.);
varying vec3 at;
varying vec3 sight;
varying vec3 geom;
varying float crest;
varying vec2 uv_run;

void vertex(){
	vec2 p=VERTEX.xz-vec2(0.,distance_run);
	float a=p.y*.633+p.x*.253+clock*1.074;
	float b=p.x*.76-p.y*.48+clock*1.31;
	float c=(p.x+p.y)*.994-clock*.854;
	float f=.31*sin(a)+.179*sin(b)+.074*sin(c);
	float dx=.0784*cos(a)+.136*cos(b)+.0736*cos(c);
	float dz=.196*cos(a)-.086*cos(b)+.0736*cos(c);
	VERTEX.y+=f;
	at=VERTEX;
	sight=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	geom=vec3(-dx,1.,-dz);
	crest=f;
	uv_run=p;
}

void fragment(){
	vec2 rip=uv_run;
	float d=length(sight);
	float swash=sin(rip.x*3.74+rip.y*4.12+clock*2.419)*.48+sin(rip.y*7.12-rip.x*1.282-clock*2.18)*.52;
	vec2 wind=vec2(.024,-.039)*clock;
	float comb=texture(foam_map,rip*vec2(.053,.136)+wind).g-.437;
	float spray=texture(foam_map,rip*vec2(.227,.368)-wind*1.83+.27*comb).g-.437;
	vec3 n=normalize(geom+vec3(.105*swash+1.38*spray,0.,-.071*swash+1.61*comb)*(1.-smoothstep(15.,57.,d)));
	vec3 v=normalize(sight);
	float edge=pow(clamp(1.-dot(n,v),0.,1.),3.);
	float light=pow(max(0.,dot(n,normalize(v+vec3(-.47,.43,.771)))),62.);
	vec3 sea=mix(vec3(.019,.224,.281),vec3(.081,.562,.576),smoothstep(-.58,.61,crest+.08*swash));
	vec3 horizon=mix(vec3(.694,.799,.786),vec3(.362,.259,.402),evening);
	sea=mix(sea,vec3(.032,.081,.181)+vec3(.034,.114,.128)*crest,evening*.84);
	sea=mix(sea,horizon,edge*.68)+vec3(1.,.797,.49)*light*.839;
	// Break up the crests without shifting the wave or flight targets.
	float foam=smoothstep(.379,.59,crest+.096*swash+1.82*comb+.97*spray);
	foam*=.41+.59*smoothstep(-.08,.101,spray);
	sea*=1.+1.66*comb+.75*spray;
	float breakers=1.-smoothstep(.054,.841,abs(length(at.xz-island)-7.51+swash*.72));
	sea=mix(sea,vec3(.856,.952,.964),max(breakers*.84,foam*.742));
	vec2 shadow=(at.xz-shade.xy)/vec2(1.21,2.19);
	sea*=1.-.67*shade.z*(1.-smoothstep(.26,1.02,length(shadow)));
	float radius=length(at.xz-pull.xy);
	float vortex=(.49+.51*sin(4.7*radius+clock*5.1))*(1.-smoothstep(.42,4.29,radius))*pull.z;
	sea=mix(sea,vec3(.244,.047,.18),vortex*.87);
	ALBEDO=mix(sea,horizon,smoothstep(38.,74.,d));
}
