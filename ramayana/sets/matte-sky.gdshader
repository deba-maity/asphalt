shader_type sky;
uniform sampler2D landscape : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 zenith : source_color = vec4(0.33,0.48,0.52,1.0);
uniform float horizon = 0.04;
uniform float vertical_span = 0.96;
uniform float repeats = 2.0;
uniform float exposure = 1.0;
void sky(){
	float lon = atan(EYEDIR.x,-EYEDIR.z)/6.283185+0.5;
	float x = 1.0-abs(fract(lon*repeats+0.25)*2.0-1.0);
	float y = 0.5-(asin(clamp(EYEDIR.y,-1.0,1.0))-horizon)/vertical_span;
	vec3 plate = texture(landscape,vec2(x,clamp(y,.004,.996))).rgb;
	COLOR = mix(plate*exposure,zenith.rgb,smoothstep(-.02,.64,-y));
}
