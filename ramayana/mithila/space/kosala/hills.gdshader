shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

// Continue the painted skyline above the ring for low angles and for
// players who tilt their view upwards. The skyline stays at its old height.
uniform float sunset=0.;
uniform bool wilderness=false;
uniform sampler2D painting:source_color,filter_linear_mipmap,repeat_enable;
varying vec3 world;
void vertex(){
	float stretch=3.41*(1.-UV.y);
	VERTEX.y+=38.*stretch;
	UV.y-=stretch;
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 src=vec2(UV.x,clamp(UV.y,.01,.99));
	if(wilderness)src.x=.023+.493*(1.-abs(fract(src.x)*2.-1.));
	vec3 painted=texture(painting,src,.79).rgb;
	float value=dot(painted,vec3(.241,.678,.081));
	vec3 hills=mix(painted,vec3(value),.11+.132*smoothstep(.34,.85,src.y));
	vec3 fog=mix(vec3(.627,.771,.861),vec3(.884,.778,.647),smoothstep(.507,.929,src.y));
	hills=mix(hills,fog,.044+.241*smoothstep(.34,.69,src.y));
	vec3 ray=normalize(world-CAMERA_POSITION_WORLD);
	float gradient=smoothstep(-.02,.77,ray.y);
	vec3 azure=mix(vec3(.699,.849,.884),vec3(.251,.527,.704),gradient);
	vec3 night=mix(vec3(.332,.295,.421),vec3(.051,.094,.193),gradient);
	vec3 direction=normalize(vec3(-.582,.13,.55));
	float halo=pow(max(0.,dot(direction,ray)),13.);
	float cloud=smoothstep(.47,.89,value)*smoothstep(.23,.711,src.y);
	vec3 shadow=vec3(.078,.102,.177)+vec3(.361,.412,.576)*value;
	vec3 evening=mix(shadow,vec3(.907,.61,.482),cloud*(.267+halo*.6));
	vec3 sky=mix(azure,night,sunset);
	sky+=vec3(.518,.212,.077)*halo*sunset;
	ALBEDO=mix(sky,mix(hills,evening,sunset),smoothstep(-.182,.21,UV.y));
}
