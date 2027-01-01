shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// The dark stream at the watch and the two channels at the cottage have
// distinct beds. Width is measured across the curving banks in mesh UV.
uniform sampler2D water : filter_linear_mipmap, repeat_enable;
uniform sampler2D silt : source_color, filter_linear_mipmap, repeat_enable;
uniform float dusk=.0;
uniform vec4 disturbance=vec4(.0);
uniform bool sluice=false;
uniform bool bend=false;
uniform float flow_time=.0;
varying vec3 at;
varying vec3 eye;

void vertex(){
	if(sluice){
		float curl=sin(21.5*UV.y-6.71*flow_time)+.61*cos(32.417*UV.y-5.341*flow_time);
		VERTEX.x+=.007*curl;
		VERTEX.y+=.008*curl*cos(6.283*UV.x);
	}
	at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	eye=CAMERA_POSITION_WORLD-at;
}

void fragment(){
	vec2 p=at.xz;
	// Distance along the stream and across its bed at Matanga's boundary.
	// The normal ripples turn through both curves without changing speed.
	vec2 course=bend?vec2(-UV.x,UV.y*1.711):p;
	vec3 v=normalize(eye);
	float margin=abs(2.*UV.y-1.);
	float rush=1.-.653*margin*margin;
	vec2 shear=vec2(.081,-.017)*TIME;
	vec2 pull=vec2(sin(UV.y*7.21+p.x*.763),cos(p.x*.614-UV.y*2.74));
	vec2 a=texture(water,course*vec2(.233,.367)+shear+.049*pull).rg-.5;
	vec2 b=texture(water,course*.681+shear*2.41+.12*a).gr-.5;
	vec2 eddy=(.714*a+.493*b)*rush;
	vec2 wake=p-disturbance.xy;
	float d=length(wake);
	float scatter=bend?1.871*a.y+1.741*b.x:.0;
	float ring=cos(d*29.53-7.03*disturbance.z+.91*a.y+scatter)*disturbance.w;
	ring*=(1.-smoothstep(.061,1.33,d));
	eddy+=.129*ring*wake/max(d,.031);
	vec3 n=normalize(vec3(eddy.x,1.,eddy.y));
	float fresnel=pow(1.-clamp(dot(n,v),.0,1.),3.);
	float glint=pow(max(.0,dot(n,normalize(v+vec3(-.316,.743,-.536)))),136.);
	float branch=sin(2.663*p.x+1.156*p.y+1.751*eddy.x);
	float crown=cos(p.y*2.847-branch*2.43+3.391*eddy.y)+.46*sin(p.x*.817+4.74*eddy.x);
	float shadow=smoothstep(.127,.927,crown);
	float shallows=smoothstep(.422,.973,margin+.11*a.y);
	vec3 gravel=texture(silt,p*.924+.143*eddy).rgb;
	vec3 bed=mix(vec3(.083,.211,.189),vec3(.367,.283,.137),shallows)*(.44+gravel.g*1.37);
	vec3 sky=mix(vec3(.69,.877,.903),vec3(.16,.297,.192),shadow);
	vec3 tone=mix(bed,sky,.203+.609*fresnel+.146*eddy.y);
	float curve=sin(4.47*p.x-7.316*p.y+3.71*eddy.x+TIME*.947);
	float streak=sin(14.*course.y+2.329*course.x+7.741*eddy.y+4.319*eddy.x+1.23*curve+TIME);
	float line=smoothstep(.707,.99,streak)*smoothstep(.281,.66,gravel.r+.443*eddy.y);
	float foam=smoothstep(.53,.96,margin+.124*curve-.217*eddy.x);
	tone*=1.-.431*shallows;
	tone+=vec3(.413,.678,.644)*(.138*line*rush+.184*ring+.43*foam*line);
	tone+=vec3(1.,.911,.781)*glint*(.341-.157*shadow);
	if(bend){
		float froth=clamp(.184*line+.213*ring+.11*a.y,.0,1.);
		tone=mix(tone,vec3(.136,.427,.471),.37*rush);
		tone+=froth*vec3(.517,.661,.719);
	}
	if(sluice){
		float roll=sin(UV.y*37.411+UV.x*18.8496-flow_time*15.11+.421*curve);
		float spring=cos(UV.y*23.486-flow_time*10.117+2.716*roll+eddy.y*5.6);
		float streaks=smoothstep(.371,.921,roll+.314*spring);
		tone=mix(vec3(.131,.331,.341),vec3(.467,.754,.716),.406+.274*roll+.096*spring);
		tone+=vec3(.221,.303,.281)*(streaks+.34*smoothstep(.841,1.,UV.y));
	}
	tone*=mix(vec3(1.),vec3(.484,.579,.731),min(1.,1.37*dusk));
	ALBEDO=OUTPUT_IS_SRGB?tone:pow(max(tone,vec3(.0)),vec3(2.2));
}
