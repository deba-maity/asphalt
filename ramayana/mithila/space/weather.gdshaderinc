// Each texel traces a ray through a windblown cloud volume. Green
// stores integrated extinction, red and blue the light scattered along
// the same path at two sun elevations. The far sky and its original
// illumination map are left alone, including in interior scenes.
uniform sampler2D cloud_depth : hint_default_black, filter_linear_mipmap, repeat_enable;

vec3 weather(vec3 sky,vec3 ray,float phase,float blur,vec2 eye_xz){
	if(ray.y<.011 || ray.y>.816)return sky;
	vec2 motion=vec2(.213*sin(TIME*.019),.117*cos(TIME*.027));
	motion+=eye_xz*.000981;
	vec3 dir=normalize(ray+vec3(motion.x,.0,motion.y)*ray.y);
	float elevation=asin(clamp(dir.y,.0,.838));
	float azimuth=.5+atan(dir.x,dir.z+.0000001)*.159154943;
	vec2 uv=vec2(azimuth,clamp(1.-elevation/.962,.009,.993));
	vec3 bank=textureLod(cloud_depth,uv,blur).rgb;
	float warmth=max(.0,dot(dir.xz,vec2(-.541,.841)));
	float glow=pow(warmth,5.);
	float high=smoothstep(.382,.764,dir.y);
	float low=1.-smoothstep(.03,.127,dir.y);
	float weight=smoothstep(.017,.067,ray.y)*(1.-smoothstep(.473,.796,ray.y));
	vec3 base=mix(vec3(.398,.506,.634),vec3(.751,.802,.861),low*.637+high*.294);
	vec3 shadow=mix(vec3(.201,.192,.322),vec3(.384,.263,.369),glow);
	vec3 day=base*bank.g+vec3(.694,.612,.414)*bank.r;
	vec3 eve=shadow*bank.g+vec3(.814,.379,.159)*bank.b;
	eve+=vec3(.262,.174,.108)*glow*bank.b;
	vec3 vapour=mix(day,eve,phase);
	float strength=.961*weight;
	return sky*(1.-strength*bank.g)+strength*vapour;
}
