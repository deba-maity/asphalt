shader_type canvas_item;
uniform float dusk = 0.0;
uniform float cut = 0.0;
uniform float gold = 0.0;
void fragment(){
	vec4 c=texture(TEXTURE,UV);
	vec2 d=UV-.5;
	float y=dot(c.rgb,vec3(.24,.68,.08));
	vec3 grey=mix(vec3(y),c.rgb,.935+dusk*.08);
	vec3 key=mix(vec3(.017,.027,.045),vec3(.038,.018,.0),smoothstep(.14,.85,y));
	vec3 base=(grey-.38)*1.036+.38+key*.59;
	vec3 twilight=base*mix(vec3(.52,.60,.78),vec3(1.,.789,.582),smoothstep(.18,.92,y));
	twilight+=vec3(.088,.027,-.028)*smoothstep(.3,.96,c.r-c.b*.31);
	base=mix(base,twilight,dusk);
	base+=vec3(.067,.012,-.043)*gold*smoothstep(.24,.8,y);
	float vignette=1.-smoothstep(.10,.56,dot(d,d))*.23;
	COLOR=vec4(base*vignette*(1.-cut),c.a);
}
