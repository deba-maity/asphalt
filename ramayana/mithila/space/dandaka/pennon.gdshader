shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec3 silk=vec3(.62,.16,.068);
uniform float offset=0.;
uniform float dusk=0.;
varying float fold;
varying float face;

void vertex() {
	float move=TIME*4.36+offset;
	float wind=(VERTEX.x*4.102+VERTEX.y*1.39)-move;
	float gust=UV.x*(.148*sin(wind)+.043*sin(2.317*wind+.421*move)+.023*sin(3.69*wind));
	VERTEX.z+=gust;
	VERTEX.y+=UV.x*(.074*cos(wind*.834)-.118*UV.x);
	fold=.96+.171*sin(wind)+.118*cos(2.317*wind+.421*move);
	face=sin(41.*UV.y+wind*3.016);
}

void fragment() {
	vec2 uv=UV;
	float hem=min(min(uv.y,1.-uv.y),min(uv.x,1.-uv.x)*1.81);
	float gold=1.-smoothstep(.032,.043,hem);
	gold+=1.-smoothstep(.005,.012,abs(hem-.079));
	vec2 origin=vec2(.474,.5);
	vec2 p=(uv-origin)*vec2(2.,1.);
	float angle=atan(p.y,p.x);
	float radius=length(p);
	float ring=1.-smoothstep(.011,.018,abs(radius-.317));
	float petal=.227+.057*cos(8.*angle+offset);
	float sun=1.-smoothstep(petal-.018,petal,radius);
	float hole=1.-smoothstep(.141,.162,radius);
	float seed=1.-smoothstep(.083,.102,radius);
	gold=clamp(gold+ring+sun-hole+seed,.0,1.);
	float weave=.976+.021*face+.027*sin(167.*uv.y+3.13*sin(57.*uv.x));
	vec3 dye=mix(silk,vec3(1.,.79,.327),gold)*fold*weave;
	dye*=mix(vec3(1.),vec3(.98,.75,.682),dusk);
	ALBEDO=OUTPUT_IS_SRGB?dye:pow(max(dye,vec3(.001)),vec3(2.2));
}
