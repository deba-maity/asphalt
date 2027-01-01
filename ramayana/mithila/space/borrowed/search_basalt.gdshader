shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D stone : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D mineral : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D water : filter_linear_mipmap, repeat_enable;
uniform vec3 watcher;
uniform vec3 passage=vec3(.0,.0,5.18);
uniform float age=0.;
uniform float sonar=-1.;
uniform float exit_z=-41.;
uniform bool stream=false;
uniform bool rapids=false;
uniform bool glimmer=false;
uniform vec3 wash=vec3(.0);
uniform vec4 lights=vec4(0.,100.,0.,100.);
varying vec3 pos;
varying vec3 pigment;
varying vec3 eye;
varying float deposit;
varying vec2 gate;
varying float surge;
varying vec2 mirror_pos;
varying float bank;

void vertex() {
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	deposit=1.-smoothstep(.016,.038,abs(COLOR.a-.0863));
	gate=vec2(1.)-smoothstep(vec2(.016),vec2(.038),abs(COLOR.aa-vec2(.2745,.5882)));
	surge=.0;
	mirror_pos=MODEL_MATRIX[3].xz;
	float centre=passage.x;
	if(passage.z<4.)centre+=1.468*sin((passage.y-pos.z)*.507);
	bank=passage.z-abs(pos.x-centre);
	if(rapids){
		// The current can wash over a jump stone, never a submerged
		// sounding tile. Keep the crest in time with the marked interval.
		float r=length(pos.xz-wash.xy);
		surge=wash.z*(1.-smoothstep(1.39,2.46,r));
		float crest=sin(pos.x*3.2+pos.z*1.7+age*4.72)+.51*cos(pos.x*4.2-age*3.84);
		float rise=(.342*surge+.011*crest)*smoothstep(.0,.039,min(UV.y,1.-UV.y));
		VERTEX.y+=rise;
		pos.y+=rise;
	}
	pigment=COLOR.rgb;
	eye=CAMERA_POSITION_WORLD-pos;
}

void fragment() {
	vec3 sight=normalize(eye);
	vec3 n=normalize(cross(dFdx(pos),dFdy(pos))+vec3(.000001));
	n=faceforward(n,-sight,n);
	vec3 axes=n*n;
	vec3 q=pos*vec3(.612,.473,.612);
	vec3 rock=texture(mineral,q.zy).rgb*axes.x+texture(mineral,q.xz).rgb*axes.y+texture(mineral,q.xy).rgb*axes.z;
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
	float spill=1.-smoothstep(-1.1,11.3,pos.z-exit_z);
	float warm=spill*(.21+.79*pow(max(.0,-n.z+.61*n.y),2.));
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
	tint+=vec3(.596,.267,.082)*warm*(.394+grain);
	if(!stream){
		// The steeper mineral faces stay glossy. Irregular caustics and
		// hairline cracks break up the level, water-worn floor.
		float paving=level*(1.-smoothstep(.17,.46,pos.y));
		vec2 bed=vec2(dot(pos.xz,vec2(1.763,.986)),dot(pos.xz,vec2(-.631,.939)));
		vec2 veins=texture(stone,bed*.166).rg;
		vec2 joint=bed+veins*3.283+grit*.367+sin(bed.yx*1.21+1.836)+.257*sin(3.789*bed);
		float cleft=abs(sin(joint.x)+.57*sin(.731*joint.y)-.64*cos(.939*joint.x+.647*joint.y));
		float trace=1.-smoothstep(.011,.064+.63*fwidth(cleft),cleft);
		float split=smoothstep(-.52,.58,strata+.47*fold)*trace;
		float mist=smoothstep(.294,.65,grain+.59*veins.g+.126*fold);
		float gleam=pow(max(.0,dot(n,normalize(sight+vec3(.127,.38,-.977)))),26.);
		tint*=1.-paving*(.237*mist+.339*split);
		tint+=vec3(.131,.235,.267)*gleam*mist*paving*(.361+.53*pool);
		// The mineral line follows the bend in the cave. Darken the floor
		// under the ledges and catch the lantern on wet facets above it.
		float wall=1.-smoothstep(.27,1.83,bank+grain*.171);
		float floor_edge=wall*(1.-smoothstep(.0,1.31,pos.y));
		float drip=smoothstep(.56,.812,grain+.146*sin(21.*pos.x+17.*pos.z+fold*2.13));
		vec3 cold=vec3(.097,.204,.268);
		float line=smoothstep(.21,.49,seam)*smoothstep(.47,.74,fold);
		tint*=1.-.473*floor_edge-.13*wall*(1.-level);
		tint+=cold*wall*(.61*rim+.66*lead+.119)*drip*pool;
		tint+=vec3(.076,.094,.102)*line*(.11+.34*pool)*paving;
		tint+=vec3(.122,.356,.388)*deposit*(.156+(.291+.608*lead)*pool);
		tint+=vec3(1.,.54,.18)*gate.x*spill*(.126+.36*rim+.37*lead);
		float through=1.-smoothstep(-3.317,-.097,pos.z-exit_z);
		vec2 beam=(pos.xy-vec2(passage.x,1.86))*vec2(.57,.417);
		float source=exp(-dot(beam,beam));
		// Warm light behind the branches falls on the actual portal.
		// Do not wash out the darker enamel between its gilded ribs.
		vec3 porch=pigment*vec3(1.27,1.149,.81)*(.61+.203*n.y+.312*source+.192*grain);
		porch+=vec3(1.,.617,.193)*(.063+.15*rim+.137*gate.x);
		tint=mix(tint,porch,through);
		tint=mix(tint,pigment*(.937+.514*source),gate.y*through);
		tint+=vec3(.23,.117,.047)*source*through*(1.-through);
	}
	if (stream) {
		vec2 flow=pos.xz*vec2(.37,.24);
		vec2 a=texture(stone,flow+vec2(.013,.089)*age).rg;
		vec2 b=texture(stone,flow*2.13-vec2(.073,.141)*age+a*.387).gb;
		vec2 wave=(a+b-.748)*1.456;
		float pull=sin(dot(pos.xz,vec2(1.372,2.714))+age*1.887+wave.y*8.13);
		float swell=cos(dot(pos.xz,vec2(.411,-.973))+.54*pull+wave.x*7.3-age);
		wave+=.132*sin(3.12*pos.xz+wave.yx*7.23+age*vec2(.617,-1.727)+pull+1.83*swell);
		vec2 eddy=texture(water,pos.xz*.237+vec2(.042,.171)*age).rg-.5;
		vec3 surface=normalize(vec3(wave.x*.253+eddy.x*.683,1.,wave.y*.294+eddy.y*.771));
		float streak=pow(max(.0,dot(surface,normalize(sight+vec3(.27,.772,-.72)))),38.);
		vec2 foam=texture(stone,pos.xz*vec2(.71,1.184)+.317*wave+age*vec2(.07,.141)).rg;
		float wake=sin(5.61*pos.x+2.128*pos.z+age*3.14+19.981*foam.r+8.31*eddy.x);
		float swash=sin(7.121*pos.z+22.18*foam.g+3.2*wave.x+2.8*wake+8.22*eddy.y);
		vec3 bed_colour=mix(vec3(.019,.073,.104),vec3(.073,.284,.327),clamp(.43+wave.y+.33*eddy.x,.0,1.));
		tint=bed_colour*(.547+.53*pool)+vec3(.322,.598,.621)*(.84*streak+.41*rim);
		tint+=smoothstep(.59,1.,swash)*smoothstep(-.19,.23,wave.x)*vec3(.092,.146,.157)*smoothstep(-.088,.916,wake);
		if(rapids){
			float distance_out=length(pos.xz-wash.xy)+foam.y*.34;
			float foam_edge=1.-smoothstep(.118,.72,abs(distance_out-1.812-.114*swash));
			float white=smoothstep(.167,.712,swash+.81*foam.g+.541*wake);
			float froth=surge*(.29+.73*white)+.301*foam_edge*wash.z;
			tint=mix(tint,vec3(.663,.893,.901),min(.91,froth));
		}
		if(glimmer){
			vec2 offset=mirror_pos;
			if(abs(offset.y-lights.y)<.71)offset=offset.x<.0?lights.xy:lights.zw;
			vec2 reflection=(pos.xz-offset+eddy*.31)*vec2(1.83,.82);
			float trace=exp(-3.7*dot(reflection,reflection));
			tint+=vec3(.899,.631,.261)*trace*(.84+.24*swash);
			vec2 centre=pos.xz-mirror_pos;
			float s=fract(.47*age+mirror_pos.y*.33);
			float drop=abs(length(centre+wave*.053)-1.27*s);
			tint+=vec3(.143,.236,.213)*(1.-s)*(1.-smoothstep(.021,.076,drop));
		}
		tint*=.49+.51*smoothstep(.03,1.35,bank+.143*wave.x);
		tint+=vec3(.63,.376,.143)*spill;
	}
	float haze_band=smoothstep(7.13,24.,d)*(1.-spill);
	tint=mix(tint,vec3(.031,.058,.091),haze_band*.691);
	tint+=vec3(.177,.672,.732)*ripple;
	ALBEDO=OUTPUT_IS_SRGB?tint:pow(max(tint,vec3(.001)),vec3(2.2));
}
