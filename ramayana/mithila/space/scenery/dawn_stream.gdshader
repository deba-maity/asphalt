shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

// The high bank and the shallows share an edge. Distort reflections
// across the water and compress them towards that edge.
uniform sampler2D ripple : filter_linear_mipmap, repeat_enable;
uniform sampler2D earth : source_color, filter_linear_mipmap, repeat_enable;
uniform float evening = 0.;
varying vec3 p;
varying vec3 eye;

void vertex(){
	float edge=smoothstep(.0,.483,UV.y);
	float drift=sin(VERTEX.z*.94+VERTEX.x*.639-.48*TIME);
	float long_wave=sin(VERTEX.x*2.074-VERTEX.z*1.218+1.19*TIME+1.447*drift);
	float short_wave=sin(VERTEX.x*.817+VERTEX.z*2.218+1.467*TIME-.761*long_wave);
	VERTEX.y+=edge*(.017*long_wave+.012*short_wave)-.119*(1.-edge);
	p=VERTEX;
	eye=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(p,1.)).xyz;
}

void fragment(){
	vec2 q=p.xz;
	vec2 stream=vec2(-.021,.084)*TIME;
	vec2 a=texture(ripple,q*vec2(.133,.148)+stream*.577).rg-.5;
	vec2 b=texture(ripple,q.yx*vec2(-.257,.441)+stream-.136*a).gr-.5;
	vec2 waves=.873*a+.481*b;
	vec3 n=normalize(vec3(waves.x*.742,1.,waves.y*.623));
	vec3 v=normalize(eye);
	vec3 key=normalize(vec3(.396,.334,-.746));
	float sun=pow(max(.0,dot(n,normalize(v+key))),81.);
	float grazing=pow(1.-clamp(dot(v,n),.0,1.),3.273);
	float shore=UV.y+waves.x*.837+.083*sin(3.37*q.y+TIME*2.143);
	float foam=smoothstep(.076,.341,abs(a.x-b.y))*(1.-smoothstep(.117,.561,shore));
	float shallow=1.-smoothstep(.224,2.041,shore);
	vec3 bed=texture(earth,q*.317+waves*.081).rgb;
	vec3 blue=mix(vec3(.058,.253,.267),vec3(.103,.163,.227),evening);
	vec3 sand=mix(vec3(.411,.51,.264),vec3(.19,.319,.247),evening);
	vec3 pool=mix(blue,sand*(.413+bed.r*1.44),shallow);
	float wood=smoothstep(.131,.733,-UV.x+waves.y+.186*sin(.631*q.y)+.219*cos(2.153*q.y));
	float shade=.963-.483*wood-.173*shallow;
	vec3 sky=mix(vec3(.839,.861,.811),vec3(.383,.442,.499),evening);
	vec3 cover=mix(sky,vec3(.171,.294,.19),wood*.946);
	vec3 colour=mix(pool*shade,cover,.096+.691*grazing);
	colour+=vec3(.237,.247,.226)*foam;
	colour+=vec3(1.,.782,.453)*sun*(1.-.631*wood);
	ALBEDO=colour;
}
