shader_type spatial;
render_mode unshaded,cull_back;

#include "res://mithila/space/promise/lamplight.gdshaderinc"
#include "res://mithila/space/promise/reflection.gdshaderinc"
#include "res://mithila/space/promise/occluders.gdshaderinc"

uniform sampler2D trim : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 warp;
varying vec3 weft;
varying vec3 normal_axis;
varying vec3 eye;
varying vec3 exposure;

void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	warp=normalize(MODEL_NORMAL_MATRIX*TANGENT);
	weft=normalize(MODEL_NORMAL_MATRIX*BINORMAL);
	eye=CAMERA_POSITION_WORLD-p;
	exposure=vec3(1.);
	if(sunset>.001)exposure=lit_at_dusk(p,normal_axis,normalize(eye),TIME,.51);
	vec2 lit=actor_light(p,normal_axis,1.);
	exposure*=sqrt(lit.x)*(.65+.35*lit.y);
}

void fragment(){
	vec3 thread=texture(trim,UV).rgb;
	vec2 tilt=(thread.rg-.5)*1.27;
	// A raised clasp is part of the same skinned surface as the cords.
	// Its gold has a smoother finish than the fibres behind it.
	float mount=step(.5,-UV.y);
	tilt*=1.-.87*mount;
	vec3 n=normalize(normal_axis+tilt.x*warp+tilt.y*weft);
	vec3 v=normalize(eye);
	vec3 sun=normalize(vec3(-.46,.72,.55));
	float key=smoothstep(-.54,.87,dot(n,sun));
	float rim=pow(1.-clamp(dot(v,n),.0,1.),3.);
	float shine=max(dot(n,normalize(sun+v)),0.);
	float hem=step(.50,UV.y);
	vec3 base=mix(vec3(.259,.083,.041),vec3(.38,.072,.052),hem);
	vec3 silk=base*(.62+.51*key)+vec3(.114,.069,.037)*(pow(shine,12.)+.8*rim);
	vec3 r=reflect(-v,n);
	vec3 room=nearby_light(r);
	vec3 gilt=vec3(.969,.641,.249)*(.18+.34*key+.62*room);
	gilt+=vec3(.599,.475,.313)*pow(shine,29.)+rim*vec3(.154,.119,.074);
	float foil=clamp(thread.b*1.15,.0,1.);
	vec3 finish=mix(silk,gilt,foil);
	if(mount>.0){
		float cut=floor(-UV.y+.5);
		vec3 alloy=vec3(.96,.623,.207)*(.144+.46*key+.68*room);
		float gloss=pow(shine,48.);
		vec3 metal=alloy+vec3(.713,.591,.399)*gloss+vec3(.123,.076,.049)*rim;
		vec3 cabochon=mix(vec3(.009,.272,.23),vec3(.43,.034,.056),step(2.5,cut));
		vec3 bevel=cabochon*(.54+.76*key+.56*rim)+.22*room+vec3(.81,.734,.609)*gloss;
		finish=cut<1.5?metal:(cut>3.5?metal*vec3(.694,.573,.391):bevel);
	}
	ALBEDO=exposure*finish*(.17+.91*COLOR.r);
}
