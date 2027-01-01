// The island moves during the flight and faces the other way for the
// bridge and the mountain crossing. Transform the wet edges with it.
// x is Z displacement, y is the signed heading, z the height above sea.
uniform vec3 harbour = vec3(0.);
uniform float landing_z = 0.;

vec3 cliff_wash(vec3 water,vec2 position,vec3 sight,float crest,vec2 scroll) {
	if(harbour.y==0.)return water;
	vec2 p=vec2(position.x,position.y-harbour.x)*harbour.y;
	float x=abs(p.x);
	if(p.y<16. || p.y>52. || x>43.)return water;
	vec2 delta=vec2(x-25.7,p.y-31.7);
	float stack=length(delta*vec2(.812,1.032))-5.42;
	float edge=35.65+sin(.82*p.x)+.46*sin(3.272*p.x);
	// Leave the central channel open up to the foot of the doors.
	float bank=max(max(edge-p.y,3.87-x),x-37.1);
	float shelf=min(bank,max(39.91-p.y,x-5.11));
	if(landing_z>.0){
		vec2 here=vec2(x,p.y-landing_z);
		float pier=max(here.x-2.93,-here.y);
		float knoll=length(here*vec2(.91,1.))-4.97;
		float grove=length((here-vec2(9.3,4.4))*vec2(1.14,.81))-4.029;
		shelf=min(shelf,min(pier,min(grove,knoll)));
	}
	float shallow=min(shelf,stack)-.79*harbour.z;
	float cast=min(shelf,stack)-harbour.y*1.811;
	float fold=texture(foam_map,scroll*.131+clock*vec2(.014,-.076)).g-.437;
	float swash=texture(foam_map,scroll.yx*.306+vec2(fold,.072*clock)).r-.635;
	float draw=shallow+1.561*fold+1.621*swash-.664*crest;
	float lace=1.-smoothstep(.067,.441,abs(draw-.697));
	float foam=1.-smoothstep(-.494,1.367,draw);
	float cliff_shade=(1.-smoothstep(.71,4.737,cast))*smoothstep(-8.52,-2.11,harbour.z);
	vec3 shoal=mix(vec3(.046,.426,.417),vec3(.041,.149,.186),evening);
	vec3 shore=mix(water,shoal,.526*(1.-smoothstep(-.618,4.41,draw)));
	shore*=1.-.517*cliff_shade;
	vec3 breaker=mix(vec3(.797,.915,.872),vec3(.358,.394,.472),evening);
	float white=.241+.691*smoothstep(-.104,.153,swash+fold+.087*crest);
	shore=mix(shore,breaker,white*(.461*lace+.531*foam));
	float end=smoothstep(16.,20.,p.y)*(1.-smoothstep(44.,52.,p.y));
	end*=1.-smoothstep(39.,43.,x);
	return mix(water,shore,end*(1.-smoothstep(51.,76.,length(sight))));
}
