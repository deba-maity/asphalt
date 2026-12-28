shader_type spatial;
render_mode unshaded,cull_disabled;
#include "res://mithila/space/promise/lamplight.gdshaderinc"
#include "res://mithila/space/promise/occluders.gdshaderinc"
#include "res://mithila/space/promise/reflection.gdshaderinc"

uniform sampler2D silk:filter_linear_mipmap_anisotropic,repeat_enable;
uniform bool plain=false;
uniform vec3 dye=vec3(.493,.061,.097);
varying vec3 sight;
varying vec3 surface;
varying vec3 warp;
varying vec3 weft;
varying vec3 light;

void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	sight=CAMERA_POSITION_WORLD-p;
	surface=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	warp=normalize(MODEL_NORMAL_MATRIX*TANGENT);
	weft=normalize(MODEL_NORMAL_MATRIX*BINORMAL);
	light=vec3(1.);
	if(sunset>.001)light=lit_at_dusk(p,surface,normalize(sight),TIME,.28);
	vec2 amount=actor_light(p,surface,1.);
	light*=sqrt(amount.x)*(.58+.42*amount.y);
}

float band(float q,float at,float width,float blur){
	return 1.-smoothstep(width,width+blur,abs(q-at));
}
float petal(vec2 p,float blur){
	p.x+=.035*sin(6.*p.y);
	vec2 leaf=p;
	leaf.y+=.063;
	leaf.x*=1.94+.41*leaf.y;
	float scale=length(leaf);
	float a=band(scale,.196,.028,blur);
	float stem=(1.-smoothstep(.012,.023+blur,abs(p.x))) * (1.-smoothstep(.21,.247,p.y));
	return max(a,stem*step(-.174,p.y));
}

void fragment(){
	vec2 map=UV*vec2(1.44,14.36);
	vec2 q=map*2.9;
	q.x+=.5*mod(floor(q.y),2.);
	vec2 at=fract(q)-.5;
	float warp_mask=1.-smoothstep(.077,.54,fwidth(q.y));
	float blur=clamp(.66*(fwidth(q.x)+fwidth(q.y)),.015,.19);
	float grain=texture(silk,map).x;
	vec2 flake=texture(silk,map*2.4).xy-.5;
	float pattern=petal(at,blur);
	float edge=min(UV.x,1.-UV.x);
	edge=min(edge,(1.-UV.y)*8.22);
	float fill=1.-smoothstep(.106,.113,edge);
	float soft=clamp(fwidth(edge)*.58,.0027,.019);
	float seam=band(edge,.021,.009,soft)+band(edge,.105,.008,soft);
	float twine=band(edge,.064+.022*cos(243.*UV.y),.008,soft);
	twine+=band(edge,.064-.022*cos(243.*UV.y),.008,soft);
	float foil=mix(.064,pattern,warp_mask)*(1.-fill)*.82+seam+fill*(.231+twine*.68);
	float depth=.89+.21*grain;
	vec3 ground=dye*depth*mix(1.,.61,fill);
	vec3 v=normalize(sight);
	vec3 t=normalize(warp);
	vec3 b=normalize(weft);
	vec3 n=normalize(surface);
	n*=dot(n,v)<.0?-1.:1.;
	n=normalize(n+.91*(t*flake.x+b*flake.y));
	float facing=clamp(dot(v,n),.0,1.);
	float grazing=pow(1.-facing,3.);
	vec3 sun=normalize(vec3(-.46,.72,.55));
	vec3 h=normalize(sun+v);
	float direct=smoothstep(-.43,.83,dot(n,sun));
	float glint=clamp(dot(h,n),.0,1.);
	float sheen=pow(max(.0,1.-abs(dot(h,b))),8.)*pow(glint,3.);
	vec3 ambient=mix(vec3(.552,.542,.662),vec3(1.05,1.,.94),direct);
	vec3 cloth=ground*ambient+vec3(.152,.079,.064)*sheen+grazing*vec3(.085,.041,.047);
	vec3 room=nearby_light(reflect(-v,n));
	vec3 gilt=vec3(.944,.679,.282)*(.266+.47*direct+.615*room);
	gilt+=vec3(.533,.337,.156)*pow(glint,19.)+.083*sheen;
	if(plain){
		foil=seam*.84+twine*.34;
		gilt=cloth*vec3(.67,.38,.22);
	}
	ALBEDO=light*mix(cloth,gilt,clamp(foil,.0,1.))*(.18+.88*COLOR.r);
}