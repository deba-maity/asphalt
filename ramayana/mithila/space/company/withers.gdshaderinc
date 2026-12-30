// Neck and loose hair share the same bend, with a second hinge at the poll.
uniform vec4 arch = vec4(0.,0.,0.,1.);
uniform float flex = 0.;
uniform vec2 rhythm = vec2(0.);

vec3 turn_neck(vec3 p, vec4 q) {
	return p + 2.*cross(q.xyz, cross(q.xyz,p) + q.w*p);
}

void bend_neck(inout vec3 p, inout vec3 n, bool mane) {
	vec3 base = vec3(0.,1.31,.65);
	vec3 hinge = vec3(0.,2.037,1.343);
	float neck = smoothstep(2.141,3.022,p.y+p.z);
	float nod = flex*.5*smoothstep(3.072,3.382,p.y+p.z);
	vec4 q = normalize(mix(vec4(0.,0.,0.,1.),arch,neck));
	vec4 tilt = vec4(sin(nod),0.,0.,cos(nod));
	if (mane) {
		float free_end = smoothstep(.038,.202,abs(p.x));
		p.z -= free_end*rhythm.y*(.032+.022*sin(7.14*rhythm.x+p.z*11.));
		p.x += free_end*(.007+.014*rhythm.y)*sin(5.31*rhythm.x+p.z*16.);
	} else {
		p.x *= 1.+.012*(1.-smoothstep(.074,.51,abs(p.z)))*sin(rhythm.x*2.16);
	}
	p = turn_neck(turn_neck(p-hinge,tilt)+hinge-base,q)+base;
	n = turn_neck(turn_neck(n,tilt),q);
}
