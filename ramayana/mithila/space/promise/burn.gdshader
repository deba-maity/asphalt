shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;
uniform sampler2D smoke : filter_linear, repeat_enable;
uniform vec3 fire_pit=vec3(.0,.0,-1.25);
uniform float pit_scale=1.;
varying float fuel;
varying float age;
varying float drift;
varying float seed;
varying vec2 side;
void vertex(){
	seed=INSTANCE_CUSTOM.r*33.4;
	float t=TIME;
	float h=VERTEX.y+.5;
	float pulse=sin(t*9.83+seed)+.56*sin(t*6.1+seed*2.)+.22*sin(t*15.04+seed*.51);
	float flame=INSTANCE_CUSTOM.g*(.94+.13*pulse);
	float y=h*flame;
	float eddy=sin(y*27.-t*9.6+seed)+.39*sin(36.*y-t*16.3+.34*seed);
	float swirl=sin(y*18.-t*7.9)+.48*sin(y*31.-t*15.01+seed);
	float taper=.89-.62*h+.18*eddy+.097*sin(t*15.01-27.*y);
	vec2 base=(MODEL_MATRIX[3].xz-fire_pit.xz)/pit_scale;
	vec2 flow=vec2(.037*swirl+.019*eddy,.025*cos(seed-t*9.6+y*16.))-.392*base;
	vec2 p=VERTEX.xz*max(.07,taper)*INSTANCE_CUSTOM.b*.98+flow*h;
	VERTEX=vec3(p.x,y,p.y);
	side=p+base;
	age=h;
	fuel=clamp(1.07-h*.91-.73*length(base)+.095*eddy,.0,1.);
	drift=eddy;
}
void fragment(){
	float w=sin(83.*side.x+44.*side.y+seed+age*11.-TIME*10.5);
	vec2 a=vec2(dot(side,vec2(1.36,1.8))+.235*seed,age*.442-TIME*.523);
	float noise=texture(smoke,a).r;
	float flow=texture(smoke,vec2(side.y*3.18-side.x*3.4,age*.674-TIME*.892)+noise*.23).r;
	float t=clamp(fuel+.057*w+.72*(noise-.4)+.51*(flow-.56),.0,1.);
	vec3 light=mix(vec3(.88,.158,.006),vec3(1.08,.463,.018),smoothstep(.04,.44,t));
	light=mix(light,vec3(1.17,.932,.224),smoothstep(.35,.735,t));
	light=mix(light,vec3(1.13,1.018,.864),smoothstep(.66,1.,t));
	float foot=smoothstep(.046,.166,age);
	float haze=smoothstep(.19,.57,noise+.36*flow-.43*age+.069*drift)*(1.-smoothstep(.80,1.,age));
	float facing=abs(dot(NORMAL,VIEW));
	ALBEDO=light;
	ALPHA=foot*haze*(.46+.41*t)*smoothstep(.03,.58,facing);
}
