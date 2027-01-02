shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D cover:filter_linear_mipmap,repeat_disable;
uniform sampler2D branches:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float reach=16.;
uniform float dusk=0.;
uniform vec2 rivers[3];
uniform vec3 walker=vec3(0.);
// Optional occupied patch in world XZ, then half-width and half-depth.
uniform vec4 clearing=vec4(0.);
varying vec3 tint;
varying float distance_factor;

float seed_at(vec2 xz){
	vec3 p=fract(xz.xyx*vec3(.2193,.1477,.975));
	p+=dot(p,p.yzx+22.17);
	return fract((p.x+p.y)*p.z);
}
void vertex(){
	vec2 meadow_origin=round(CAMERA_POSITION_WORLD.xz/6.)*6.+MODEL_MATRIX[3].xz;
	vec2 pos=meadow_origin+UV2;
	float phase=seed_at(pos);
	pos+=.238*vec2(phase-.5,fract(phase*5.683)-.5);
	vec3 mask=textureLod(cover,pos/192.+.5,.0).rgb;
	float road=smoothstep(.093,.617,mask.b+.123*COLOR.b);
	float d=length(pos-CAMERA_POSITION_WORLD.xz);
	float focus=smoothstep(.334,1.276,d)*(1.-smoothstep(.687*reach,reach,d));
	float border=min(57.-abs(pos.x),86.-abs(pos.y));
	for(int i=0;i<3;i++){
		border=min(border,max(rivers[i].x-pos.y,pos.y-rivers[i].y));
	}
	vec2 from_foot=pos-walker.xz;
	float brush=1.-smoothstep(.141,.552,length(from_foot));
	vec2 wind=vec2(sin(.442*pos.x+.731*pos.y+.903*TIME),sin(1.049*pos.x-1.378*pos.y+1.697*TIME));
	float lush=.41+.317*sin(.891*pos.x+.37*pos.y)+.191*cos(.617*pos.y-1.42*pos.x)+.194*phase;
	float growth=focus*(1.-road)*smoothstep(-.02,.244,border)*(.342+.657*clamp(lush,.0,1.));
	if(clearing.z>0. && clearing.w>0.){
		vec2 edge=max(abs(pos-clearing.xy)-clearing.zw,vec2(0.));
		growth*=smoothstep(.059,.47,length(edge));
	}
	float scale=(.167+.251*COLOR.r)*growth;
	float elevated=smoothstep(.31,.85,abs(CAMERA_POSITION_WORLD.y)/max(.01,length(CAMERA_POSITION_WORLD-vec3(pos.x,0.,pos.y))));
	float width=(.076+.247*COLOR.r)*sqrt(growth)*mix(1.,.68,elevated);
	float h=VERTEX.y;
	vec2 tip=.39*wind.xx*vec2(1.,.29)+.177*wind.yy;
	vec2 offset=tip*h;
	offset+=brush*3.3*from_foot*h;
	vec3 w=vec3(pos.x,-.014,pos.y);
	w.xz+=VERTEX.xz*(width*2.026+growth*.197)+offset*scale;
	w.y+=scale*h*(1.-.75*brush);
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(w,1.);
	float scatter=pow(max(.0,dot(normalize(w-CAMERA_POSITION_WORLD),normalize(vec3(-.553,.387,.731)))),3.);
	tint=mix(vec3(.439,.463,.362),vec3(.941,.991,.835),h);
	tint+=scatter*vec3(.276,.189,.071)*h;
	tint*=mix(vec3(.891,.966,.883),vec3(1.126,.979,.729),COLOR.g);
	tint*=.811+.28*phase;
	tint=mix(tint,tint*vec3(1.51,1.216,.924),elevated*(.47+.49*phase));
	tint*=mix(vec3(1.),vec3(.592,.675,.774),mask.r);
	tint*=mix(vec3(1.),vec3(.627,.684,.746),min(1.,1.17*dusk));
	// Single tufts and the occasional seeded stem.
	float seed_head=step(.836,COLOR.b)*step(.53,lush);
	UV=(UV+vec2(seed_head,3.))*.25;
	distance_factor=smoothstep(6.,19.,d);
}
void fragment(){
	vec4 albedo=texture(branches,UV);
	ALBEDO=albedo.rgb*tint;
	ALPHA=albedo.a;
	ALPHA_SCISSOR_THRESHOLD=.426-.11*distance_factor;
}
