// The clear pixels of this view show the reflection of the sky or
// the distant tree cover. The water normal perturbs the projected image.
uniform sampler2D bank_colour:source_color,filter_linear,repeat_disable;
uniform mat4 bank_view;
uniform float mirror_weight=0.;

vec3 bank_reflection(vec3 base,vec3 point,vec2 normal_slope,float amount){
	if(mirror_weight>.0){
		point.y=-.18;
		vec4 frame=bank_view*vec4(point,1.);
		vec2 proj=frame.xy/max(.021,frame.w);
		vec2 coord=proj*vec2(.5,-.5)+.5;
		float border=smoothstep(.0,.10,min(min(coord.x,coord.y),min(1.-coord.x,1.-coord.y)));
		float intensity=border*mirror_weight*clamp(amount,.0,1.)*smoothstep(.0,.45,frame.w);
		vec2 warp=normal_slope*vec2(.14,.271);
		vec4 scene=texture(bank_colour,coord+warp);
		vec3 tinted=scene.rgb*vec3(.759,.887,.961)+vec3(.014,.027,.044);
		// Transparent WebGL clears can retain white in RGB. Ignore that
		// colour completely outside a reflected object.
		base=mix(base,tinted,.786*scene.a*intensity);
	}
	return base;
}
