shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float evening=0.;
varying vec3 point;
varying float section;
varying float soft;
varying vec3 axis;
varying vec2 wake;
varying vec3 ray;
void vertex(){
	float k=COLOR.r;
	float id=COLOR.b;
	vec3 p=VERTEX;
	section=id;
	axis=normalize(vec3(p.x,0.,p.z));
	float clock=TIME+k*197.117;
	vec3 side=vec3(-axis.z,0.,axis.x);
	if(id<.25){
		// UV.y measures elapsed time, including the initial outward flow.
		// Corrugations along the sheet run from the lip to the same impact.
		float angle=9.1*UV.y-12.7*clock;
		float a=sin(angle)+.38*sin(2.0*angle+7.2*UV.x);
		p+=axis*.016*a*UV.y+side*.019*UV.y*UV.y*sin(angle*.5);
		wake=vec2(a,k);
	}else if(id>.882){
		float t=fract(2.849*TIME+197.1*k);
		float splash=COLOR.g*6.2831853;
		float radius=(.126+.377*COLOR.a)*t;
		vec3 drift=side*cos(splash)+axis*sin(splash);
		p+=drift*radius+side*(k-.5)*.26;
		p.y+=.613*t*(1.-t)*(.57+.67*COLOR.a);
		p.y-=.04*t;
		wake=vec2(t,k);
	}else{
		wake=vec2(sin(clock),k);
	}
	// The transparent sheets draw after the portrait lens. Broaden their
	// penumbra and suppress sparkling details as the lens closes in.
	soft=smoothstep(2.64,3.37,PROJECTION_MATRIX[1][1])*smoothstep(4.,9.,distance(CAMERA_POSITION_WORLD,MODEL_MATRIX[3].xyz));
	if(id<.25)p+=side*(UV.x-.5)*.23*soft;
	VERTEX=p;
	point=(MODEL_MATRIX*vec4(p,1.)).xyz;
	ray=CAMERA_POSITION_WORLD-point;
}
void fragment(){
	vec3 eye=normalize(ray);
	float speed=UV.y*.669-TIME;
	float thread=sin(46.3*speed+59.1*UV.x+29.7*wake.y);
	float hair=sin(36.7*UV.x+3.7*speed+.72*thread);
	float shine=.5+.5*sin(82.7*speed+hair+6.41*wake.y);
	vec3 blue=vec3(.316,.649,.664);
	vec3 pearl=vec3(1.,.987,.849);
	vec3 water=blue;
	float alpha=.0;
	if(section<.25){
		float rim=pow(1.-abs(dot(axis,eye)),2.);
		float border=smoothstep(.0,.134,min(UV.x,1.-UV.x));
		float streak=smoothstep(.224,.982,.61*hair+.53*thread+.217*shine);
		float bead=smoothstep(.913,.993,shine)*max(.0,hair);
		water=mix(blue,pearl,.28+.22*rim+.396*streak+.3*bead);
		float foam=smoothstep(.937,1.,UV.y);
		water=mix(water,pearl,.751*foam);
		alpha=(.267+.312*streak+.24*shine+.21*foam+.108*rim)*border;
		alpha*=.87+.13*wake.x;
		float blur=.317*pow(max(.0,sin(3.14159*UV.x)),1.76);
		alpha=mix(alpha,blur,soft);
		water=mix(water,vec3(.614,.784,.734),soft*.936);
	}else if(section<.63){
		float pulse=sin(UV.y*19.64-6.7*TIME+.9*wake.x);
		water=mix(blue,pearl,.641+.283*pulse);
		alpha=(1.-smoothstep(.0,.952,UV.y))*(.419+.258*pulse+.054*thread);
	}else if(section<.87){
		water=mix(blue,pearl,.338+.182*hair+.116*shine);
		alpha=.72;
	}else{
		float mask=1.-smoothstep(.18,.47,length(UV-vec2(.5)));
		water=pearl;
		alpha=mask*(1.-wake.x*wake.x)*.84;
	}
	if(section>.25)alpha*=1.-.874*soft;
	ALBEDO=water*mix(vec3(1.),vec3(.53,.617,.791),evening);
	ALPHA=alpha*(1.-smoothstep(28.,49.,length(ray)));
}
