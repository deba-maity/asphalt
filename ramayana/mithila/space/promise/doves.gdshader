shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://mithila/space/ensemble/flock.gdshaderinc"
uniform bool evening;
varying vec3 plumage;
mat2 hinge(float t){
	float c=cos(t),s=sin(t);
	return mat2(vec2(c,s),vec2(-s,c));
}
void vertex(){
	float lift=INSTANCE_CUSTOM.r;
	float t=INSTANCE_CUSTOM.g*6.2831853;
	float peck=INSTANCE_CUSTOM.b;
	float section=UV.x;
	vec3 p=VERTEX;
	vec3 n=NORMAL;
	if(section>4.5){
		p.x+=UV.y*lift*.036;
		p.y+=lift*.08*clamp((-p.z-.10)*7.,0.,1.);
	}else if(section>3.5){
		// The wrist lags on the upstroke. The primaries bend behind it.
		float side=UV.y;
		vec2 span=vec2(abs(p.x)-.033,p.y-.17);
		float wrist=max(span.x-.157,0.);
		float drive=sin(t);
		mat2 outer=hinge(.55*sin(t-.89)-.28);
		mat2 shoulder=hinge(.94*drive+.29);
		vec2 wing=shoulder*(vec2(span.x-wrist,span.y)+outer*vec2(wrist,0.));
		p.xy=vec2((.033+wing.x*lift)*side,.17+wing.y*lift);
		p.z*=lift;
		n.xy=shoulder*mix(vec2(0.,1.),outer*vec2(0.,1.),smoothstep(.0,.065,wrist));
		n.x*=side;
	}else if(section>2.5){
		p.z-=lift*.107;
		p.y+=lift*.078;
	}else if(section>1.5){
		p.x*=1.-.58*lift;
	}else if(section>.5){
		p.z+=.018*peck;
		p.y-=.019*peck;
	}
	if(section<2.5&&lift<1.){
		mat2 nod=hinge(-.886*peck*(1.-lift));
		p.zy=nod*(p.zy-vec2(-.041,.126))+vec2(-.041,.126);
		n.zy=nod*n.zy;
	}
	if(section<1.5&&lift>.0){
		mat2 tuck=hinge(-.29*lift);
		p.zy=tuck*(p.zy-vec2(.0,.14))+vec2(.0,.14);
		n.zy=tuck*n.zy;
	}
	VERTEX=p;
	vec3 color=COLOR.rgb;
	float ivory=smoothstep(.43,.92,INSTANCE_CUSTOM.a);
	if(section<.5){
		color=mix(SLATE_BACK,IVORY_BACK,ivory);
		float hackles=smoothstep(.121,.182,VERTEX.y)*smoothstep(-.012,.071,VERTEX.z);
		float luster=.5+.5*sin(22.*n.x+53.*VERTEX.y+3.*n.z);
		vec3 crop=mix(mix(SLATE_NECK,IVORY_NECK,ivory),mix(SLATE_IRIDESCENCE,IVORY_IRIDESCENCE,ivory),luster);
		color=mix(color,crop,hackles);
	}else if(section<1.5){
		if(VERTEX.z>.162)color=mix(SLATE_BEAK,IVORY_BEAK,ivory);
		else if(color.b>.26 && color.r<.95)color=mix(SLATE_WINGS,IVORY_WINGS,ivory);
	}else if(section<2.5 || section>3.5){
		float crease=1.-smoothstep(.005,.016,abs(abs(VERTEX.z+.084)-.025));
		float bar=section<2.5?crease:(1.-color.b)*.72;
		color=mix(mix(SLATE_WINGS,IVORY_WINGS,ivory),mix(SLATE_BAR,IVORY_BAR,ivory),bar);
	}
	float sun=max(.0,dot(normalize(MODEL_NORMAL_MATRIX*n),vec3(-.37,.772,.511)));
	plumage=color*(vec3(.61,.64,.72)+sun*vec3(.55,.47,.32));
	if(evening)plumage*=vec3(.67,.62,.63);
	if(distance(CAMERA_POSITION_WORLD,MODEL_MATRIX[3].xyz)<.51)VERTEX=vec3(.0);
}
void fragment(){ALBEDO=plumage;}
