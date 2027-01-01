shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

// Light travels across the entrance as the same stone rolls either way.
// Local coordinates are measured from the mouth on this side of the ridge.
uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float slide=.0;
uniform float dusk=.0;
varying vec2 point;
varying vec3 eye;
varying float cover;

void vertex(){
	point=VERTEX.xz;
	cover=COLOR.r;
	eye=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float ripple(vec2 p,float t){
	float d=length(p);
	float clock=mod(t,2.971);
	float age=d-.617*clock;
	float pulse=cos(age*61.)*(1.-smoothstep(.03,.174,abs(age)));
	return pulse*(1.-smoothstep(.0,.761,d));
}

// The lane texture includes a lit edge. Mirror its source patch at each
// repeat so the cut through the middle of the chamber is continuous.
vec2 folded(vec2 p){
	return .012+.976*abs(fract(.5*p)*2.-1.);
}

void fragment(){
	vec2 p=point;
	vec2 q=mat2(vec2(.899,.438),vec2(-.438,.899))*p;
	vec3 grit=texture(rock,folded(q*.274+vec2(.387,.453))).rgb;
	vec3 sediment=texture(earth,p*.189+.071*(grit.rb-.5)).rgb;
	float grain=dot(grit,vec3(.31,.51,.18));
	float silt=dot(sediment,vec3(.21,.64,.15));
	float shelf=texture(rock,folded(p*vec2(.131,.087)+.116*sediment.rb+.531)).g;
	float bias=OUTPUT_IS_SRGB?.485:.219;
	float rough=clamp(2.13*(grain-bias)+1.57*(silt-bias)+.91*(shelf-bias),-.48,.54);
	float depth=max(.0,-p.y-4.287);
	float inside=smoothstep(-.15,1.743,depth);
	float edge=.216*rough+.127*(shelf-bias);
	float spread=.216+.093*depth;
	float reach=p.x-.317*depth-.05+edge;
	float arch=abs(reach)+.297*pow(depth*.201,3.);
	float through=1.-smoothstep(.847-spread,1.226+spread,arch);
	float exposed=1.-smoothstep(-spread,spread,reach-(slide-1.367));
	float beam=through*exposed*(1.-smoothstep(2.491,5.841,depth));
	beam*=smoothstep(.0,.647,slide);
	float damp=smoothstep(-.091,.273,grain-bias+.711*rough);
	float ripple_a=ripple(p-vec2(-1.61,-6.317),TIME);
	float ripple_b=ripple(p-vec2(1.94,-7.821),TIME+1.131);
	float flare=pow(1.-clamp(normalize(eye).y,.0,1.),3.);
	float glint=pow(max(.0,.41+.937*rough+.037*sin(3.231*TIME)),5.);
	float reflected=damp*(.221*flare+.467*glint)+.217*(ripple_a+ripple_b);
	vec3 cool=mix(vec3(.314,.251,.203),vec3(.147,.191,.214),inside);
	vec3 ambient=cool*(.549+cover*.741)*(.934+.869*rough);
	vec3 water=vec3(.211,.397,.451)*reflected;
	vec3 sun=vec3(.974,.816,.591)*beam*(.273+.394*rough);
	vec3 tone=ambient*(1.-.317*damp)+water+sun;
	tone*=mix(vec3(1.),vec3(.493,.563,.736),dusk);
	ALBEDO=OUTPUT_IS_SRGB?tone:pow(max(tone,vec3(.0)),vec3(2.2));
	ALPHA=(1.-smoothstep(-4.071,-1.487,p.y))*(1.-smoothstep(4.96,7.07,abs(p.x)));
}
