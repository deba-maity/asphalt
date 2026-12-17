shader_type spatial;
render_mode unshaded,cull_disabled;
#include "res://mithila/space/promise/lamplight.gdshaderinc"

uniform sampler2D grain : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D fibres : filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec3 chest=vec3(.0);
uniform vec3 shoulder=vec3(.0);
uniform vec3 blade=vec3(.0);
uniform vec3 back_mount=vec3(.0);
uniform vec3 waist=vec3(.0);
uniform vec3 left_palm=vec3(100.);
uniform vec3 right_palm=vec3(100.);
varying vec3 light;
varying vec3 normal_world;
varying vec3 eye;
varying vec3 position;
varying vec3 local;

float shade(vec3 p,vec3 palm){
	vec3 v=p-palm;
	return 1.-.52*exp(-127.*dot(v,v));
}
void vertex(){
	if(COLOR.b>.0){
		// The strap and its two piping strips share one arc coordinate.
		vec3 delta=mix(chest,shoulder,smoothstep(.29,.531,UV.x));
		delta=mix(delta,blade,smoothstep(.564,.687,UV.x));
		delta=mix(delta,back_mount,smoothstep(.688,.774,UV.x));
		delta=mix(delta,waist,smoothstep(.763,.891,UV.x));
		VERTEX+=COLOR.b*delta;
	}
	local=VERTEX;
	position=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	eye=CAMERA_POSITION_WORLD-position;
	light=vec3(1.);
	if(sunset>.001)light=lit_at_dusk(position,normal_world,normalize(eye),TIME,.27);
}
float thread(float t){
	return (.5+.5*sin(6.283185*t))*(1.-smoothstep(.15,.73,fwidth(t)));
}
void fragment(){
	vec3 v=normalize(eye);
	vec3 n=normalize(normal_world);
	float kind=COLOR.r;
	float ambient=COLOR.g*shade(position,left_palm)*shade(position,right_palm);
	vec3 key=normalize(vec3(-.39,.84,.47));
	vec3 h=normalize(key+v);
	float lum=.5+.5*dot(n,key);
	float sky=.5+.5*n.y;
	float facing=clamp(dot(n,v),.0,1.);
	float rim=pow(1.-facing,3.);
	float gloss=max(.0,dot(n,h));
	float satin=pow(gloss,15.);
	vec3 color;
	float shine=.0;
	if(kind<.10){
		// Alternating polished staves and a narrow, darker joint.
		vec2 wood=UV*vec2(21.,1.);
		float a=wood.x+.032*sin(14.*wood.y+38.*UV.x);
		vec3 grain_map=texture(fibres,vec2(a*.619,wood.y*.46)).rgb;
		float long_light=.19+grain_map.r*1.21;
		long_light+=.052*sin(192.*a+sin(61.*wood.y));
		long_light+=.115*fract(floor(wood.x)*.618);
		float cut=smoothstep(.43,.495,abs(fract(wood.x)-.5));
		float ridge=.047*thread(11.*a+.12*sin(71.*wood.y));
		float shade_under_lace=abs(fract(UV.x*14.+abs(UV.y-.5))-.5);
		long_light*=1.-.37*cut-.26*exp(-13.*shade_under_lace)+ridge;
		color=vec3(.507,.187,.072)*long_light;
		shine=.054+.121*grain_map.g;
	}else if(kind<.2){
		color=vec3(.206,.086,.034)*(.87+.26*thread(UV.x*44.));
		shine=.073;
	}else if(kind<.31){
		vec3 r=reflect(-v,n);
		float band=smoothstep(.29,.54,r.y)+.63*smoothstep(.76,.87,-r.y);
		float fine=thread(UV.x*74.+UV.y*1.23);
		color=vec3(.92,.597,.231)*(.27+.724*band+.074*fine);
		color+=vec3(.257,.193,.086)*rim;
		shine=.782;
	}else if(kind<.51){
		// Rawhide covers and individually twisted lacing.
		float twill=thread(26.*UV.x+2.*UV.y);
		float worn=texture(grain,UV*vec2(3.,1.)).b;
		color=vec3(.797,.622,.405)*(.64+.21*twill+.28*worn);
		shine=.074;
	}else if(kind<.66){
		color=vec3(.562,.116,.062)*(.747+.31*thread(UV.x*43.));
		shine=.116;
	}else if(kind<.82){
		vec2 d=UV-.5;
		vec3 patch=texture(grain,UV*1.37).rgb;
		float r=length(d)+.014*(patch.b-.5);
		float edge=1.-smoothstep(.397,.512,r);
		vec2 delta=d-vec2(.032,-.046)*(1.-COLOR.a);
		float centre=length(delta)+.026*(patch.g-.5);
		float stain=1.-smoothstep(.108,.223,centre-.014*COLOR.a);
		float pitch=.112*thread(61.*r);
		vec3 raw=vec3(.872,.712,.473)*(.737+.396*patch.b+pitch);
		raw*=.764+.236*edge;
		color=mix(raw,vec3(.133,.089,.067)*(.73+.462*patch.r+pitch),stain);
		shine=.061;
	}else if(kind>.932){
		float vline=UV.x*14.+.04*sin(39.*UV.y);
		float fiber=texture(fibres,vec2(vline*.472,UV.y*.41)).g;
		float node=exp(-61.*abs(local.y-.34));
		float stripe=.148*thread(vline*5.+.07*sin(191.*local.y));
		color=vec3(.917,.555,.167)*(.782+.326*fiber+stripe-.31*node);
		shine=.303+.103*fiber;
	}else{
		float border=1.-smoothstep(.103,.181,min(UV.y,1.-UV.y));
		float stitches=thread(UV.x*112.);
		vec3 wool=vec3(.338,.098,.041);
		color=mix(wool,vec3(.826,.543,.254),border*(.52+.47*stitches));
		color*=.82+.42*texture(fibres,UV.yx*vec2(.39,4.)).g;
		shine=.093;
	}
	float exposure=.28+.19*sky+.63*lum;
	vec3 bounce=vec3(.95,.756,.56)*(.045+.15*rim+.864*pow(gloss,64.));
	ALBEDO=(color*exposure+shine*(bounce+.321*satin))*light*ambient;
}