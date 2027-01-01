shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://mithila/space/promise/air.gdshaderinc"

uniform sampler2D stone : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D ground : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D shade : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform float dusk=.257;
varying vec3 pos;
varying vec3 normal_world;
varying vec3 colour;
varying flat int kind;
varying float deposit;

void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	colour=COLOR.rgb;
	kind=int(floor(COLOR.a*(255./16.)));
	deposit=VERTEX.x;
}

void fragment(){
	vec3 n=normalize(normal_world);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-pos);
	n=faceforward(n,-eye,n);
	vec3 axis=normalize(vec3(-.364,.743,.561));
	float light=smoothstep(-.49,.86,dot(n,axis));
	float face=1.-smoothstep(.33,.91,abs(n.y));
	float sun=pow(max(.0,dot(-eye,axis)),4.);
	float cover=texture(shade,pos.xz/192.+.5).r*(1.-smoothstep(.471,5.16,pos.y));
	vec3 key=mix(vec3(.438,.478,.542),vec3(1.147,1.103,.983),light);
	key*=mix(vec3(.8,.786,.871),vec3(1.),smoothstep(-.27,.96,pos.y));
	key*=mix(vec3(1.),vec3(.617,.604,.737),dusk);
	vec3 surface=colour;
	if(kind==5){
		// Only the occupied cavern has a trickle. The shimmer bows
		// around the raised centre and follows the damp footprint.
		vec2 flow=pos.xz*vec2(.41,.271);
		vec3 a=texture(normal_map,flow-vec2(.011,.113)*TIME).rgb-.5;
		vec3 b=texture(normal_map,flow*2.81+vec2(.063,-.186)*TIME+a.xy*.219).rgb-.5;
		float rim=pow(1.-abs(dot(eye,n)),3.);
		vec3 wave=normalize(vec3(.51*a.x+.23*b.x,1.,.46*a.y+.19*b.y));
		float sheen=pow(max(.0,dot(wave,normalize(eye+axis))),46.);
		surface=mix(vec3(.106,.232,.182),vec3(.347,.571,.571),rim+.51*(a.z+b.y));
		surface+=vec3(.761,.877,.887)*sheen;
	}else{
		// Continuous mineral beds across separately placed cliffs.
		vec3 p=pos*vec3(.418,.387,.418);
		vec3 weight=n*n;
		vec3 grit=texture(stone,p.zy).rgb*weight.x+texture(stone,p.xy).rgb*weight.z
			+texture(stone,p.xz).rgb*weight.y;
		vec2 uv=pos.xz*mat2(vec2(.736,.439),vec2(-.473,.746));
		vec3 dust=texture(ground,.183*uv+pos.y*vec2(.083,.177)).rgb;
		float fault=(dot(grit,vec3(.367,.451,.182))-.419);
		float leak=dust.g-.441;
		float iron=sin(2.71*uv.x+pos.y*5.713+uv.y*.634+4.67*fault);
		float bedding=sin(uv.x*.816-uv.y*1.16+pos.y*4.673);
		float beds=pos.y*1.894+.067*uv.y+.113*uv.x+fault*.718+leak*.817+.163*iron+.13*bedding;
		float filter_width=fwidth(beds);
		float flake=abs(fract(beds)-.5);
		float seam=1.-smoothstep(.017,.076+filter_width*.31,flake);
		float highlight=1.-smoothstep(.034,.141,abs(flake-.108));
		float structure=(.153*highlight-.344*seam)*(1.-smoothstep(.031,.286,filter_width));
		structure*=smoothstep(-.849,.436,bedding+.831*iron);
		surface*=clamp(.984+1.253*fault+1.416*leak+.081*iron+structure*face,.41,1.413);
		if(kind>=1 && kind<=3){
			// Broken ochre veins follow the bedding planes. Two scales
			// of erosion break them into faint hairlines in the clay.
			vec2 q=uv*(kind==1?1.381:2.053);
			vec3 erosion=texture(ground,q*.541+dust.gb*.463).rgb;
			float drift=sin(q.x*1.41+q.y*1.337+iron*1.424);
			float vein=dot(q,vec2(.381,.146))+.131*drift+.287*bedding
				+fault*.769+leak*.624+(erosion.r-.519)*.529;
			float edge=abs(fract(vein)-.5);
			float footprint=fwidth(vein);
			float cracks=(1.-smoothstep(.006,.023+.313*footprint,edge))
				*(1.-smoothstep(.053,.224,footprint))*smoothstep(-.781,.941,drift+bedding);
			float chalk=smoothstep(.041,.237,leak+.731*fault);
			float worn=kind==2?smoothstep(.531,1.094,abs(deposit)):.33;
			surface*=.967-.176*cracks-.174*worn+.06*drift+.054*bedding+.862*(erosion.g-.43);
			surface+=vec3(.064,.047,.026)*chalk;
			if(kind==3){
				float grass=smoothstep(.48,1.496,abs(deposit)+.283*drift+.2*iron);
				surface*=mix(vec3(.798,.757,.774),vec3(.413,.689,.381),grass);
			}
		}
	}
	surface*=key*(1.-.39*cover);
	float haze=woodland_fog(distance(CAMERA_POSITION_WORLD,pos),pos.y);
	ALBEDO=mix(surface,woodland_light(min(1.,dusk*1.256),sun),haze);
}
