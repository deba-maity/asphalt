shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled;
uniform sampler2D sky : source_color,filter_linear_mipmap,repeat_enable;
uniform float moment=0.;
uniform vec3 water_level=vec3(0.);
varying vec3 p;
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 q=p.xz-water_level.xz;
	float d=length(q);
	float t=moment;
	float wave=cos(d*184.-t*12.)*exp(-14.*d)*.58+cos(d*61.+t*3.141)*.092;
	vec2 ripple=.015*vec2(sin(94.*q.x-23.*q.y+1.83*t),sin(98.*q.y+12.*q.x+2.16*t));
	vec3 n=normalize(vec3(ripple.x+q.x*wave,1.,ripple.y+q.y*wave));
	vec3 reflected=reflect(normalize(p-CAMERA_POSITION_WORLD),n);
	vec2 uv=vec2(atan(reflected.x,reflected.z)/TAU+.5,.5-asin(clamp(reflected.y,-1.,1.))/PI);
	vec3 cloud=texture(sky,uv,.74).rgb;
	vec3 light=mix(vec3(.071,.218,.221),cloud,.39+.115*wave);
	float fleck=pow(clamp(dot(reflected,normalize(vec3(-.16,1.,.134))),.0,1.),136.);
	light+=vec3(.33,.411,.367)*fleck+vec3(.31,.494,.517)*pow(max(0.,1.-reflected.y),4.);
	light+=vec3(.111,.037,.007)*smoothstep(.075,.181,d)*(.5+.5*cos(atan(q.y,q.x)*29.+ripple.x*38.));
	float edge=smoothstep(.139,.179,d);
	ALBEDO=mix(light,vec3(.98,.639,.235),.39*edge+.23*edge*wave);
}
