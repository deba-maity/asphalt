shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying vec3 leaf;

void vertex() {
	// A different release interval for every sprig. Wind tracks the reeds.
	vec3 trunk=MODEL_MATRIX[3].xyz;
	float phase=INSTANCE_CUSTOM.x;
	float t=fract(phase+TIME*(.049+.022*INSTANCE_CUSTOM.y));
	float drop=smoothstep(.0,.71,t);
	float gust=sin(dot(trunk.xz,vec2(.442,.731))+TIME*.903);
	float a=phase*58.+TIME*2.58;
	float roll=phase*11.+1.22*sin(TIME*4.4+phase*32.);
	float span=.11+.067*INSTANCE_CUSTOM.z;
	span*=smoothstep(0.,.04,t)*(1.-smoothstep(.62,.74,t));
	span*=1.-smoothstep(16.,35.,distance(CAMERA_POSITION_WORLD,trunk));
	float s=sin(a), c=cos(a);
	vec3 u=vec3(c,0.,s);
	vec3 v=vec3(-s*cos(roll),sin(roll),c*cos(roll));
	VERTEX=span*(u*VERTEX.x+v*VERTEX.y);
	VERTEX+=vec3(.62*gust+1.88*drop+.34*cos(a),.065+(1.-drop)*3.71,.38*sin(a)+.56*drop);
	leaf=mix(vec3(.24,.36,.056),vec3(.86,.47,.062),INSTANCE_CUSTOM.w);
	leaf*=.68+.31*abs(cos(roll));
}

void fragment() {
	float arc=1.-pow(abs(UV.x*2.-1.),1.55);
	if(abs(UV.y*2.-1.)>arc) discard;
	ALBEDO=leaf*(.82+.23*step(.5,UV.y));
}
