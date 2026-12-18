shader_type canvas_item;
uniform float dusk = 0.0;
uniform float cut = 0.0;
uniform float watch=0.;
uniform float gold = 0.0;
uniform float storm=0.;
uniform float lightning=0.;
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
	if(watch>.0){
		vec2 delta=(UV-vec2(.49,.752))*vec2(1.45,1.);
		float pool=exp(-dot(delta,delta)*5.25)*(.916+.059*sin(TIME*5.3)+.024*cos(TIME*13.72));
		vec3 night=base*vec3(.411,.529,.681)+vec3(.008,.012,.023);
		vec3 fire=base*vec3(1.173,.62,.242)+vec3(.042,.006,.0);
		base=mix(base,night+fire*pool,watch);
	}
	if(storm>.0){
		vec3 haze=mix(c.rgb,vec3(y),.237)*vec3(.754,.899,1.11)+vec3(.003,.014,.026);
		base=mix(base,haze+lightning*vec3(.271,.337,.381)*(.42+.74*y),storm);
	}
	COLOR=vec4(base*vignette*(1.-cut),c.a);
}
