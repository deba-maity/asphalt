// One horizontal revolution. Each half of the texture holds a whole
// panorama of the same cloud volume, lit at a different solar elevation.
uniform sampler2D heavens:source_color,filter_linear_mipmap,repeat_enable;

vec3 cloud_light(vec3 ray,float dusk,float blur){
	float angle=atan(ray.x,ray.z)*.159154943;
	float elevation=asin(clamp(ray.y,-.99999,.99999));
	float level=clamp(.848-.63661977*elevation,.005,.993);
	float breeze=smoothstep(.093,.376,elevation);
	float offset=.0043*breeze*sin(TIME*.0526+ray.x*1.54)+.0014*ray.x*ray.z;
	vec2 addr=vec2(.5+angle+offset,.5*level);
	vec3 day=textureLod(heavens,addr,blur).rgb;
	vec3 late=textureLod(heavens,addr+vec2(.0,.5),blur).rgb;
	vec3 sky=mix(day,late,dusk);
	float height=mix(.73,.158,dusk);
	vec3 light=normalize(vec3(-.541,height/sqrt(1.-height*height),.841));
	float arc=max(0.,dot(ray,light));
	float aureole=pow(arc,137.)*.156+pow(arc,517.)*.236;
	float disc=smoothstep(.999893,.999945,arc);
	float sun=disc*.783+aureole;
	sky+=sun*mix(vec3(.936,.865,.648),vec3(1.,.583,.196),dusk);
	return sky;
}

// Preserve the city in the painted valley on the approach to Mithila.
// Let the new terrain come through where the two ends of the mural meet.
vec3 valley(sampler2D painting,vec3 ray,float dusk,bool wild,float blur){
	vec3 sky=cloud_light(ray,dusk,blur);
	float arc=fract(atan(ray.x,ray.z)*.159154943);
	float x=1.-abs(fract(arc*1.5)*2.-1.);
	if(wild)x=.023+.483*(1.-abs(fract(arc*2.)*2.-1.));
	float y=clamp((.289-ray.y)/.475,.004,.991);
	vec3 hills=textureLod(painting,vec2(x,y),blur+.67).rgb;
	float value=dot(hills,vec3(.241,.678,.081));
	vec3 distance_color=mix(hills,vec3(value),.16);
	vec3 fog=mix(vec3(.617,.729,.784),vec3(.909,.798,.672),smoothstep(.543,.944,y));
	vec3 mid=mix(distance_color,fog,.069+.225*smoothstep(.34,.636,y));
	float warm=pow(max(0.,dot(ray,normalize(vec3(-.541,.154,.841)))),6.);
	vec3 orange=vec3(.139,.113,.245)+vec3(.334,.433,.516)*value+vec3(.327,.115,.025)*warm;
	mid=mix(mid,orange,dusk);
	float coverage=smoothstep(.394,.591,y);
	coverage*=wild?.516:.91*smoothstep(.001,.031,min(arc,1.-arc));
	return mix(sky,mid,coverage);
}
