shader_type spatial;
render_mode unshaded,cull_disabled;
#include "res://mithila/space/promise/lamplight.gdshaderinc"
#include "res://mithila/space/promise/occluders.gdshaderinc"
#include "res://mithila/space/promise/reflection.gdshaderinc"

uniform sampler2D painting:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D needlework:filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec3 wardrobe=vec3(1.,0.,0.);
uniform int panel=0;
uniform bool ceremony=false;
uniform bool royal_blue=false;
uniform bool procession=false;
uniform bool ascetic=false;
uniform vec3 hermit_dye=vec3(1.);
uniform bool river_silk=false;
uniform vec3 border_colour=vec3(-1.);
uniform vec3 silk_colour=vec3(.43,.069,.128);
uniform vec3 dye=vec3(1.);
varying vec3 normal_axis;
varying vec3 warp;
varying vec3 weft;
varying vec3 eye_ray;
varying vec3 twilight;
varying float occlusion;

void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	eye_ray=CAMERA_POSITION_WORLD-p;
	normal_axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	warp=normalize(MODEL_NORMAL_MATRIX*TANGENT);
	weft=normalize(MODEL_NORMAL_MATRIX*BINORMAL);
	twilight=vec3(1.);
	if (sunset>.001) twilight=lit_at_dusk(p,normal_axis,normalize(eye_ray),TIME,.32);
	vec2 lit=actor_light(p,normal_axis,1.);
	twilight*=sqrt(lit.x)*(.57+.43*lit.y);
	occlusion=dot(COLOR.rgb,wardrobe);
}

void fragment(){
	vec3 surface=texture(painting,UV).rgb;
	vec3 stitch=texture(needlework,UV).rgb;
	float foil=smoothstep(.025,.946,stitch.b);
	float gold=foil;
	vec3 ground=surface*dye;
	// The second band of the younger prince's travel silk carries the
	// olive pleats. Thread, relief and folded border follow the same UVs.
	if(panel==0 && UV.y<-.5) {
		vec3 olive=vec3(.29,.322,.157)*clamp(.147+surface.r*1.45,.49,1.21);
		ground=mix(olive*dye,ground,foil);
	}
	if(river_silk) {
		// Alternating warp and weft preserve the undyed metallic print.
		float fibre=.719+.288*stitch.r+.265*stitch.g;
		vec3 silk=dye*fibre*clamp(.44+surface.r*1.15,.53,1.27);
		ground=mix(silk,surface*vec3(1.,1.12,1.26),foil);
	}
	if(ascetic) {
		// Uneven madder and ochre in a plain hand-woven cloth. The
		// selvage uses undyed yarn on the same loom as the centre field.
		float fibre=clamp(.52+.76*stitch.x+.27*stitch.y,.71,1.27);
		float base=panel==2 ? surface.r : surface.g;
		vec3 bark=panel==0 ? vec3(.638,.291,.103) :
			(panel==1 ? vec3(.229,.057,.026) : vec3(.476,.197,.064));
		ground=hermit_dye*bark*fibre*clamp((panel==2 ? .50+.81*base : .773+1.8*base),.61,1.18);
		ground=mix(ground,vec3(.74,.465,.216)*fibre,foil*.43);
		gold=.0;
	}
	if(ceremony) {
		// Spun pomegranate and ivory with warm metallic edging. Keep the
		// original thread luminance when changing the dye in late scenes.
		if(panel==2) {
			vec3 cream=vec3(.886,.797,.636)*clamp(.205+surface.r*.952,.48,1.16);
			if(royal_blue) cream=vec3(.071,.195,.431)*clamp(.37+surface.r*.92,.7,1.36);
			if(procession) cream=vec3(.036,.364,.353)*clamp(.328+surface.r*.967,.68,1.29);
			if(border_colour.r>=.0)cream=border_colour*clamp(.37+surface.r*.91,.73,1.39);
			ground=mix(cream,surface,.95*foil);
		}else{
			vec3 red=silk_colour*clamp(.137+surface.g*2.75,.44,1.21);
			if(panel==1) red*=vec3(.91,.86,.81);
			ground=mix(red,surface,foil);
		}
	}
	vec3 v=normalize(eye_ray);
	vec3 geometric=normalize(normal_axis)*(FRONT_FACING?1.:-1.);
	vec2 bump=(stitch.xy-.5)*(panel==2?.73:1.12);
	vec3 t=normalize(warp);
	vec3 b=normalize(weft);
	vec3 n=normalize(geometric+bump.x*t+bump.y*b);
	vec3 key=normalize(vec3(-.46,.72,.55));
	float light=dot(n,key);
	float direct=smoothstep(-.43,.88,light);
	float sky=n.y*.5+.5;
	float facing=clamp(dot(n,v),.0,1.);
	float rim=pow(1.-facing,3.);
	vec3 diffuse=mix(vec3(.49,.523,.634),vec3(.791,.782,.823),sky);
	diffuse=mix(diffuse,vec3(1.112,1.041,.934),direct);
	diffuse+=vec3(.063,.036,.025)*smoothstep(-.38,.31,n.z);
	// Parallel bundles of fibres light up across the cut of the garment.
	vec3 h=normalize(key+v);
	float nh=clamp(dot(h,n),.0,1.);
	float spindle=dot(h,t);
	float yarn=pow(max(.0,1.-spindle*spindle),25.)*pow(nh,4.);
	float crossgrain=pow(max(.0,1.-pow(abs(dot(h,b)),2.)),42.)*pow(nh,8.);
	float gleam=.089*yarn+.052*crossgrain+.174*rim*(.33+.67*direct);
	vec3 sheen=(vec3(.41,.377,.37)+.83*ground)*gleam;
	float visibility=smoothstep(.01,1.,occlusion);
	vec3 cloth=ground*diffuse+sheen;
	if (gold>.001){
		// No extra fragments or transparent layer for the gold thread.
		vec3 reflected=nearby_light(reflect(-v,n));
		float spark=pow(nh,31.);
		vec3 zari=ground*(.555+.34*direct)+vec3(.31,.184,.076)*dot(reflected,vec3(.32,.57,.11));
		zari+=vec3(.73,.46,.207)*(.30*crossgrain+.29*yarn+.48*spark+.18*rim);
		cloth=mix(cloth,zari,gold);
	}
	ALBEDO=twilight*cloth*(.24+.30*visibility+.46*occlusion);
}
