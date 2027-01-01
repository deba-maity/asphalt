shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

// A sheltered tidal channel is visible between and beside the abutments.
// Its displaced points stay above the underlying district floor.
uniform sampler2D ripple : filter_linear_mipmap, repeat_enable;
uniform float dusk = .0;
varying vec3 p;
varying vec3 sight;

void vertex(){
	VERTEX.y+=.191+.049*sin(VERTEX.z*1.714+TIME*1.363)+.053*cos(VERTEX.x*1.871+TIME*.871);
	p=VERTEX;
	sight=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(p,1.)).xyz;
}

void fragment(){
	vec2 wind=vec2(-.031,.017)*TIME;
	vec2 a=texture(ripple,p.xz*vec2(.116,.246)+wind).gr-.5;
	vec2 b=texture(ripple,p.xz*.43+.138*a-wind*1.41).rg-.5;
	vec2 flow=.821*a+.458*b;
	vec3 eye=normalize(sight);
	vec3 n=normalize(vec3(flow.x,1.,flow.y));
	float edge=pow(1.-clamp(dot(eye,n),0.,1.),3.);
	float sun=pow(max(.0,dot(n,normalize(eye+vec3(-.39,.631,.416)))),84.);
	vec3 deep=mix(vec3(.041,.251,.287),vec3(.049,.089,.146),dusk);
	vec3 reflected=mix(vec3(.761,.843,.814),vec3(.436,.367,.489),dusk);
	float side=sign(p.z);
	float bank=2.693+.347*sin(.71*p.x+side*2.448)+.381*cos(1.351*p.x*side)+.166*sin(p.x*2.719);
	float shore=bank-abs(p.z)+.423*flow.x;
	float shoal=1.-smoothstep(-.214,1.276,shore);
	float high=abs(p.x)-5.143;
	float near_piles=1.-smoothstep(.0,1.761,high+.461*flow.y);
	float glint=smoothstep(.14,.436,abs(flow.x-.72*flow.y));
	vec3 surface=mix(deep,reflected,.721*edge)+vec3(.071,.143,.114)*shoal;
	surface+=(.493-.264*dusk)*sun*vec3(1.,.813,.438);
	surface*=1.-.437*near_piles;
	surface=mix(surface,reflected,(.431*shoal+.244*near_piles)*glint);
	ALBEDO=surface;
}
