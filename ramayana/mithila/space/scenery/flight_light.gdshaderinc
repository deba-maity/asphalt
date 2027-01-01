// Static light on the five raised flight sets, in metres relative to the
// local water plane. Ground, wet sand and wave troughs share the footprint.
// The blue channel stores the level of the bed, independent of the tide.
uniform sampler2D banks : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform bool mapped = false;

vec3 site(vec2 p){
	vec2 uv=p/96.+vec2(.5);
	float fade=1.-smoothstep(44.,47.7,max(abs(p.x),abs(p.y)));
	return texture(banks,uv).rgb*fade;
}

vec3 daylight(vec2 shadow){
	vec3 pool=mix(vec3(1.),vec3(.423,.482,.594),shadow.x);
	return pool*(1.-.424*shadow.y);
}
