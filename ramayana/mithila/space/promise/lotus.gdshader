shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float evening=0.;
varying vec3 tone;
varying vec3 spec;
void vertex(){
	vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float ripple=sin(.843*w.x+.687*w.z+1.86*TIME);
	float breeze=sin(dot(w.xz,vec2(.442,.731))+TIME*.903);
	VERTEX.y+=.0071*ripple;
	VERTEX.xz+=vec2(.036,.018)*breeze*smoothstep(.126,.61,VERTEX.y);
	vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 sun=normalize(vec3(-.364,.743,.561));
	vec3 eye=normalize(CAMERA_POSITION_WORLD-w);
	float leaf=COLOR.a<.45?1.:0.;
	float key=abs(dot(n,sun));
	float foam=.711+.38*key+.17*pow(max(.0,dot(sun,-eye)),4.);
	vec3 day=mix(vec3(1.08,1.,.982),vec3(.973,1.118,1.077),leaf);
	tone=COLOR.rgb*foam*day;
	float gloss=pow(abs(dot(normalize(sun+eye),n)),21.);
	spec=gloss*vec3(.927,.923,.686)*(.08+.22*leaf);
	tone*=mix(vec3(1.),vec3(.629,.618,.78),evening);
}
void fragment(){
	float edge=abs(UV.x-.5)*2.;
	float vein=1.-smoothstep(.0,.075,edge);
	ALBEDO=tone*(1.-.069*vein+.084*edge)+spec;
}
