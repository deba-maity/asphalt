shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform float silver;
void fragment() {
	vec3 n=normalize(NORMAL);
	float key=smoothstep(-.57,.96,dot(n,normalize(vec3(.61,.74,.64))));
	float glint=pow(max(.0,dot(n,normalize(vec3(.55,.84,.95)))),14.);
	vec3 c=COLOR.rgb;
	if(c.r<.19)c+=vec3(.43,.41,.4)*silver*silver;
	ALBEDO=c*mix(vec3(.43,.39,.37),vec3(1.04,.94,.82),key)+vec3(.18,.14,.09)*glint;
}
