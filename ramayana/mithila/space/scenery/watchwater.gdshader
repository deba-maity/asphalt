shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, shadows_disabled, depth_draw_never;

// Both shoals share the river's normal texture, current and clock. UVs
// hold signed distance to rock and lee exposure from the island meshes.
uniform sampler2D swell : filter_linear_mipmap, repeat_enable;
uniform float clock = .0;
uniform float dusk = .0;
varying vec3 place;

void vertex(){
	place=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float tide=.64*sin(place.z*.991+place.x*.583+clock*1.542)+.32*sin(place.z*.539-place.x*.44+clock*.732);
	float breakage=1.-smoothstep(.016,.754,abs(UV.x));
	float ripple=.54+.43*sin(12.5*UV.x+place.z*3.85-3.982*clock);
	VERTEX.y+=.022*tide+COLOR.r*breakage*ripple*.092;
}

void fragment(){
	vec2 p=place.xz;
	vec2 stream=vec2(-clock,.0);
	vec3 a=texture(swell,(p+stream*.612)/4.12).rgb-.5;
	vec3 b=texture(swell,(p+stream*.904+a.xy*.147)/1.924).rgb-.5;
	vec3 c=texture(swell,(p*vec2(.782,1.233)+stream*.887-b.xy*.056)).rgb-.5;
	float foaminess=COLOR.r/max(.017,COLOR.g);
	float sand=1.-smoothstep(.13,1.28,UV.x);
	float grit=a.x*.531+b.y*.714+c.z*.438;
	float reach=UV.x-.084+.293*grit;
	float contact=1.-smoothstep(.071,.68,abs(reach));
	// The current presses against the upstream face. On the lee side
	// only broken streaks remain between the darker eddies.
	vec2 du=vec2(dFdx(UV.x),dFdy(UV.x));
	vec2 dp=vec2(dFdx(p.x),dFdy(p.x));
	float into=dot(du,dp)/max(.000007,length(du)*length(dp));
	float windward=1.-smoothstep(-.86,.78,into+.259*grit);
	float eddy=sin(25.7*reach-clock*5.281+1.21*a.y);
	float wake=sin(4.92*p.x+13.16*p.y-clock*4.098+4.51*b.y+3.76*c.x+1.27*a.x);
	float froth=smoothstep(-.11,.731,eddy+.41*wake+1.393*grit);
	float braid=smoothstep(-.14,.65,wake+1.597*(b.x-c.z));
	float ripple=contact*(.167+froth*.481+windward*.419)+UV.y*(.131+.529*braid);
	float milky=smoothstep(-.107,.601,ripple)*(.73+.318*a.y)*foaminess;
	vec3 body=mix(vec3(.187,.242,.201),vec3(.129,.364,.35),foaminess);
	vec3 cream=vec3(.831,.903,.849)+.154*grit;
	float shadow=1.-smoothstep(-.04,.357,reach);
	vec3 wave=mix(body,cream,clamp(milky+.157*braid,.0,1.));
	wave*=1.-.39*dusk;
	float fade=1.-smoothstep(36.,81.,distance(CAMERA_POSITION_WORLD,place));
	float alpha=.323*shadow+.192*sand+.527*milky+.312*UV.y;
	ALBEDO=OUTPUT_IS_SRGB?wave:pow(max(wave,vec3(.0)),vec3(2.2));
	ALPHA=clamp(alpha,.0,.934)*COLOR.g*fade;
}
