shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
uniform float sunset=0.;
uniform sampler2D painting : source_color, filter_linear_mipmap;
uniform vec4 upper_sky : source_color = vec4(.6314,.7961,.7922,1.0);
void fragment() {
	// Retain the painted distant city. Reduce the contrast of fine brushwork
	// with optical distance, retaining a sharp skyline behind the near trees.
	vec2 step_uv=1./vec2(textureSize(painting,0));
	vec3 far_view=texture(painting,UV,.78).rgb;
	far_view=.54*far_view+.23*texture(painting,UV+step_uv*vec2(.88,.53),.64).rgb
		+.23*texture(painting,UV-step_uv*vec2(.88,.53),.64).rgb;
	float grey=dot(far_view,vec3(.246,.687,.067));
	vec3 distance_color=mix(far_view,vec3(grey),.11+.134*smoothstep(.34,.85,UV.y));
	float air=smoothstep(.34,.69,UV.y);
	vec3 haze_color=mix(vec3(.619,.76,.844),vec3(.874,.772,.608),smoothstep(.507,.929,UV.y));
	distance_color=mix(distance_color,haze_color,.038+.268*air);
	ALBEDO=mix(upper_sky.rgb,distance_color,smoothstep(.0,.115,UV.y));
	if(sunset>.001){
		vec3 sky=ALBEDO;
		float value=dot(sky,vec3(.21,.72,.07));
		vec3 shadow=vec3(.089,.118,.181)+vec3(.345,.361,.528)*value;
		vec3 haze=mix(vec3(.215,.216,.36),vec3(1.03,.61,.322),smoothstep(.52,.94,value));
		float cloud=smoothstep(.50,.90,value)*smoothstep(.18,.65,UV.y);
		vec3 orange=mix(shadow,haze,cloud);
		ALBEDO=mix(sky,orange,sunset);
	}
}
