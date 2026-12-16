shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float clock=-1.;
varying vec3 light;
void vertex(){
	float seed=INSTANCE_CUSTOM.x;
	float side=INSTANCE_CUSTOM.y>.5?1.:-1.;
	float roll=INSTANCE_CUSTOM.z;
	vec3 origin=MODEL_MATRIX[3].xyz;
	// An impulse from the aisle on either side. Separate the launch, fall
	// and landing clocks so the petal never rewinds its spin on contact.
	float launch=.28+seed*4.9+sin(seed*43.)*.36;
	float v=1.20+.42*roll;
	float throw_y=1.94+.31*seed;
	float start=1.526+.114*sin(seed*39.37);
	float hang=(start+throw_y)/v;
	hang-=throw_y*exp(-3.*hang)/v;
	float t=clamp(clock-launch,0.,hang);
	float height=max(.0,start+throw_y*(1.-exp(-3.*t))-v*t);
	float drift=smoothstep(.0,.24,height);
	float phase=seed*181.;
	float pitch=sin(phase+t*6.26);
	float flutter=cos(roll*15.+t*4.76);
	float rise=1.-exp(-1.67*t);
	// Leave a clear pocket around the raised stone altar.
	float end_x=mix(1.71,.23,roll);
	float hearth=1.-smoothstep(.70,.95,abs(origin.z+1.25));
	end_x=mix(end_x,max(.835+seed*.139,end_x),hearth);
	vec3 shift=vec3(side*mix(abs(origin.x),end_x,rise),height+.011+.003*roll,origin.z);
	shift+=vec3(.128*pitch,.073*abs(pitch),.172*flutter)*(drift*rise);
	float theta=drift*(1.53*pitch+.464*flutter);
	float spin=roll*192.+t*(3.07+seed*1.67);
	vec3 petal=VERTEX;
	petal.y+=.0044*sin(3.14159*UV.y)+.0018*cos(UV.x*6.283);
	petal.yz=mat2(vec2(cos(theta),-sin(theta)),vec2(sin(theta),cos(theta)))*petal.yz;
	petal.xz=mat2(vec2(cos(spin),-sin(spin)),vec2(sin(spin),cos(spin)))*petal.xz;
	float bounce=.24/(.46+dot(shift-vec3(0.,.68,-1.25),shift-vec3(0.,.68,-1.25)));
	float rim=smoothstep(.2,.93,abs(UV.x-.5)*2.);
	light=COLOR.rgb*(vec3(.84,.73,.67)*(.88+.12*rim+.24*drift+.17*abs(pitch)*drift)+vec3(1.,.62,.21)*bounce);
	VERTEX=shift-origin+petal*(.81+roll*.61)*smoothstep(.0,.074,t);
}
void fragment(){ALBEDO=light;}
