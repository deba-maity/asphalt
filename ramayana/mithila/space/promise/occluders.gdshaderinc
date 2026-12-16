// Estimate the penumbra cast by the head and moving hands at each vertex.
// The radii are in world units. The emitter broadens with distance from the
// nearest point of the occluder. Attenuate the ambient and key separately.
uniform mat4 occluders;

vec2 sphere_shadow(vec4 sphere,vec3 p,vec3 n,vec3 l) {
	vec3 offset=sphere.xyz-p;
	float r=sphere.w;
	float d2=dot(offset,offset);
	float inv=inversesqrt(max(.00001,d2));
	float reach=dot(offset,l);
	float dist=d2*inv;
	float facing=smoothstep(-.36,.58,dot(n,offset)*inv);
	float separation=smoothstep(r*.52,r*1.07,dist);
	float near=1.-smoothstep(.0,.19,dist-r);
	float ambient=facing*separation*near*min(1.,r*inv);
	float radius=sqrt(max(.0,d2-reach*reach));
	float blur=.012+.337*max(.0,reach);
	float blocked=1.-smoothstep(r-blur,r+blur,radius);
	float direct=blocked*smoothstep(r*.28,r*1.32,reach);
	direct*=separation*(1.-smoothstep(.21,.64,dist))*(.28+.72*facing);
	return vec2(ambient,direct);
}

vec2 actor_light(vec3 p,vec3 n,float head) {
	if(occluders[0].w<=.0)return vec2(1.);
	vec3 key=vec3(-.45314,.70926,.54179);
	if(sunset>.0) {
		vec3 late=wedding_fire?normalize(vec3(.0,.79,-1.25)-p):normalize(vec3(-.77,.35,-.54));
		key=normalize(mix(key,late,sunset));
	}
	vec2 skull=sphere_shadow(occluders[0],p,n,key);
	vec2 jaw=sphere_shadow(occluders[1],p,n,key);
	float neck=1.-smoothstep(.031,.123,length(occluders[1].xyz-p));
	jaw.x=max(jaw.x,neck*.97);
	vec2 left=sphere_shadow(occluders[2],p,n,key);
	vec2 right=sphere_shadow(occluders[3],p,n,key);
	vec2 shade=max(max(skull,jaw)*head,max(left,right));
	return vec2(1.)-min(vec2(1.),shade)*vec2(.44,.73);
}
