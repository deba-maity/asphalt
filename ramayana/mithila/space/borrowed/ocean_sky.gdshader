shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform float evening = 0.;
uniform float clock = 0.;
varying vec3 ray;
void vertex(){
	ray=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-CAMERA_POSITION_WORLD;
}
void fragment(){
	vec3 d=normalize(ray);
	float band=smoothstep(-.02,.56,d.y);
	vec3 horizon=mix(vec3(.694,.799,.786),vec3(.362,.259,.402),evening);
	vec3 high=mix(vec3(.155,.437,.658),vec3(.051,.064,.176),evening);
	vec3 sky=mix(horizon,high,band);
	vec3 star=normalize(vec3(-.47,.43-.31*evening,.771));
	float sun=max(.0,dot(star,d));
	sky+=vec3(1.,.529,.247)*(.248*pow(sun,13.)+.47*pow(sun,172.));
	sky=mix(sky,vec3(1.,.875,.618),smoothstep(.99923,.99962,sun));
	vec2 p=d.xz/max(.134,d.y);
	float stripes=sin(.41*p.x+2.787*p.y+clock*.037)+.51*cos(3.17*p.x+4.33*p.y)+.206*cos(2.64*p.x-8.6*p.y);
	sky+=smoothstep(.96,1.671,stripes)*smoothstep(.052,.36,d.y)*mix(vec3(.157),vec3(.122,.074,.049),evening);
	ALBEDO=sky;
}
