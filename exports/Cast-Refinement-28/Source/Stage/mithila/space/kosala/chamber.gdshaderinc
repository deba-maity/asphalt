// A room-sized lighting rig. x is the chamber centre. y and abs(z) are
// the lamp offsets. A positive z adds a matching pair on the camera side.
// w controls the flame. A zero vector disables all indoor lighting.
uniform vec4 chamber_lights=vec4(0.);

vec3 to_lamp(vec3 p,float side){
	float z=chamber_lights.z;
	float row=z>0. && p.z>0.?z:-abs(z);
	return vec3(chamber_lights.x+side*chamber_lights.y,1.291,row)-p;
}

float flame_phase(float x,float t){
	return .971+.049*sin(t*8.731+x)+.045*cos(13.01*t+x*1.71)+.062*sin(t*2.315+x);
}

float brass_light(vec3 p,vec3 n,vec3 view,float side,float t,float silk){
	vec3 offset=to_lamp(p,side);
	float d2=dot(offset,offset);
	vec3 push=offset*inversesqrt(.0001+d2);
	float falloff=chamber_lights.w*flame_phase(side,t)/(.61+d2);
	float wrap=smoothstep(-.42,.84,dot(n,push));
	float polish=pow(max(.0,dot(n,normalize(view+push))),16.);
	return (1.61*wrap+.28+polish*(.53+silk))*falloff;
}

vec3 silk_light(vec3 p,vec3 n,vec3 view,float t,float silk,float dusk){
	float spill=brass_light(p,n,view,-1.,t,silk)+brass_light(p,n,view,1.,t,silk);
	float skylight=smoothstep(-.36,.79,dot(n,vec3(-.84,.39,-.35)));
	vec3 bounce=mix(vec3(.821,.764,.69),vec3(.36,.37,.51),dusk);
	bounce+=skylight*mix(vec3(.44,.43,.386),vec3(.17,.21,.29),dusk);
	return bounce+vec3(1.16,.637,.258)*spill*(.4+.6*dusk);
}
