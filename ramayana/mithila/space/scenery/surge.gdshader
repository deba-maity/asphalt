shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://mithila/space/scenery/sea.gdshaderinc"

uniform float crown = 10.;
uniform bool unbroken = false;
uniform bool funnel = false;
varying vec3 point;
varying float splash;
varying vec3 sight;
varying vec3 sea_point;
varying vec3 sea_slope;
varying float ripple;

void vertex() {
	vec3 p = VERTEX;
	splash = step(.055,COLOR.a);
	if (!funnel) {
		// Match waterline() in ocean_current, including reversed X.
		float h = unbroken ? crown-.431*sin(p.x*.615)
			: mix(2.047,crown,smoothstep(1.27,8.43,abs(p.x)));
		float edge = smoothstep(22.,40.,abs(p.x));
		float foam = smoothstep(7.9,9.71,p.y);
		p.y = mix(p.y,h*p.y*.1,step(.0,p.y));
		p.y += foam*(.113*sin(p.x*2.312+TIME*2.147)+.052*sin(p.x*3.182-TIME));
		p.y = mix(p.y,-1.441,edge);
		p.z += foam*.137*cos(p.x*1.46+TIME*1.31);
		point = vec3(p.x,VERTEX.y,p.z);
	} else {
		point = p;
	}
	sea_point = (MODEL_MATRIX*vec4(p,1.)).xyz;
	sight = CAMERA_POSITION_WORLD-sea_point;
	sea_point.y -= 184.;
	vec3 gradient;
	ripple = tide_at(sea_point.xz-vec2(.0,distance_run),gradient);
	sea_slope = gradient;
	VERTEX = p;
}

void fragment() {
	vec2 uv = vec2(point.x,point.y-.37*point.z);
	float height = point.y*.1;
	if (funnel) {
		uv = vec2(dot(point.xz,vec2(.748,.663)),point.y*.54);
		height = .34+.217*sin(point.y*2.183-uv.x*1.448-TIME*4.11+point.z*.296);
	}
	vec2 st = uv*vec2(.156,.084);
	vec2 current = vec2(.011,.061)*TIME;
	float swell = texture(foam_map,st-current).g;
	float stream = texture(foam_map,st*vec2(3.22,2.03)-current*2.3+swell*.14).r;
	float foam = texture(foam_map,st*vec2(8.47,6.43)-current*3.7+stream*.29).g;
	float noise = clamp((swell+stream+foam-1.311)*2.67,-.63,.681);
	if (funnel) {
		height+=.163*sin(1.77*uv.x+point.y*1.323+noise*3.119-TIME*2.37);
		noise=.71*noise+.186*sin(uv.x*1.83-point.y*2.47-4.37*TIME);
	}
	float foam_line = smoothstep(.65,1.02,height+.41*noise);
	float boil = smoothstep(.38,.71,noise+height*.23);
	vec3 deep = vec3(.026,.226,.294);
	vec3 surface = mix(deep,vec3(.189,.654,.657),smoothstep(.062,.925,height+.43*noise));
	surface *= (.929+.433*noise);
	surface *= mix(vec3(1.),vec3(.412,.475,.745),evening);
	vec3 white = mix(vec3(.859,.984,1.),vec3(.631,.679,.831),evening);
	float froth = splash*(funnel ? .253+.63*noise : .923);
	surface = mix(surface,white,max(froth,.769*max(foam_line,boil)));
	vec3 haze = mix(vec3(.694,.799,.786),vec3(.362,.259,.402),evening);
	surface = mix(surface,haze,.78*smoothstep(35.,82.,length(sight)));
	if (funnel) {
		vec3 spray=mix(vec3(.321,.491,.558),white,.49+noise*.53);
		surface=mix(surface,spray,.25+.37*smoothstep(6.,14.,point.y));
		surface=mix(surface,haze,.91*smoothstep(13.86,19.71,point.y+noise*1.39));
	}
	float blend = smoothstep(.033,2.76,sea_point.y-ripple);
	if (blend < 1.) {
		vec2 flow = sea_point.xz-vec2(.0,distance_run);
		vec3 water = water_surface(sea_point.xz,sight,sea_slope,ripple,flow);
		surface = mix(water,surface,blend);
	}
	ALBEDO = surface;
}
