shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;
varying vec2 bank;
void vertex(){
	bank=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
float print_soft(vec2 p, vec2 centre, vec2 radii){
	vec2 r=(p-centre)/radii;
	return 1.-smoothstep(.36,1.,dot(r,r));
}
void fragment(){
	vec2 p=bank;
	float shadow=print_soft(p,vec2(.0,.0),vec2(.44,.57))*.48;
	shadow+=print_soft(p,vec2(.72,-.26),vec2(.92,.45))*.33;
	shadow+=print_soft(p,vec2(-.61,.49),vec2(.43,.55))*.45;
	shadow+=print_soft(p,vec2(-.26,.23),vec2(1.50,.84))*.18;
	ALBEDO=vec3(.093,.079,.063);
	ALPHA=min(.66,shadow);
}
