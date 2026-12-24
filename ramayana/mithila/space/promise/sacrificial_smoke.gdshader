shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D turbulence : repeat_enable,filter_linear;
uniform float seconds=0.;
uniform float wind=0.;
uniform float thickness=.36;
uniform float ash=0.;
uniform float broad=0.;

void vertex(){
	float h=1.-UV.y;
	VERTEX.x+=wind*(h*h*2.1+sin(seconds*1.16+h*4.53)*h*.37);
	VERTEX.z+=.19*h*sin(seconds*1.47+h*5.73+UV.x*2.31);
}

void fragment(){
	vec2 t=vec2(UV.x-.5,1.-UV.y);
	vec2 p=t*vec2(1.6,.67)+vec2(-wind*seconds*.068,-seconds*.093);
	float curl=texture(turbulence,p*.71).r;
	float q=texture(turbulence,vec2(p.x+.21*curl,p.y)*1.03+vec2(.11,-seconds*.083)).r;
	float grit=texture(turbulence,p*2.37+vec2(-seconds*.17,.16)).r;
	float edge=(.023+.319*t.y+.096*q+.06*grit);
	edge=mix(edge,.306+.133*q,broad);
	float meander=(curl-.5)*.237*(.16+t.y);
	float side=1.-smoothstep(.04,1.,abs(t.x-meander)/edge);
	float v=smoothstep(.0,.13,t.y)*(1.-smoothstep(.42,1.,t.y));
	float wisp=clamp(.77*q+.48*grit-.13,.0,1.);
	vec3 hot=mix(vec3(.98,.43,.13),vec3(.8,.713,.647),smoothstep(.0,.37,t.y));
	vec3 soot=mix(vec3(.163,.161,.22),vec3(.47,.426,.435),wisp);
	ALBEDO=mix(hot,soot,ash);
	ALPHA=thickness*v*side*wisp;
}
