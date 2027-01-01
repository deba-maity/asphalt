shader_type spatial;
render_mode unshaded,cull_back,depth_draw_never,shadows_disabled;

// Local height follows each bent strand from the wood through the crown.
// The three sets of strands have independent scale and phase in nik.gd.
varying float height;
varying float flicker;
varying vec3 local;
varying float phase;

void vertex(){
	height=UV.y;
	phase=UV.x*3.717+MODEL_MATRIX[0].z*11.381;
	float rise=height*height;
	float pulse=sin(TIME*9.2+phase-height*5.2);
	float drift=cos(phase+TIME*7.391-height*3.6);
	flicker=.851+.117*sin(TIME*12.1+phase)+.108*pulse;
	VERTEX.x+=.11*pulse*rise+.071*height*sin(TIME*3.871);
	VERTEX.z+=.101*drift*height;
	VERTEX.y+=(.167*pulse+.247*drift)*rise;
	local=VERTEX;
}
void fragment(){
	float eddy=sin(TIME*15.531+local.x*34.91-height*14.317+phase);
	float swirls=sin(TIME*9.713-height*31.158+local.z*36.727+eddy*.619);
	float facing=abs(dot(normalize(NORMAL),VIEW));
	float warmth=height+.16*eddy+.081*swirls-.14*facing;
	float root=1.-smoothstep(.04,.553,warmth);
	float red=smoothstep(.121,.89,warmth);
	vec3 fire=mix(vec3(1.18,.601,.057),vec3(1.36,1.1,.613),root);
	fire=mix(fire,vec3(1.,.134,.017),red);
	ALBEDO=fire*(flicker+.12);
	float width=.28+.77*sqrt(facing);
	ALPHA=width*(1.-smoothstep(.373,1.,warmth))*(.94-.29*height);
}
