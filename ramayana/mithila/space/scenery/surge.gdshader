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
		p.z += foam*(.35*cos(p.x*1.46+TIME*1.31)+.16*sin(p.x*.71-TIME*.831));
		p.y += foam*(.172*sin(p.x*1.491-TIME*.857)+.13*sin(p.x*3.341+TIME*.617));
		point = vec3(p.x,VERTEX.y,p.z);
	} else {
		// Let the lower curtain trail the rotating core. Keep the same
		// centre and radius at head height as the steering challenge.
		float fan=1.-smoothstep(.0,3.81,p.y);
		float neck=smoothstep(5.1,13.72,p.y);
		vec2 wind=vec2(sin(.423*p.y+clock*.973),cos(.515*p.y-clock*.831));
		p.xz+=wind*(.193+.61*neck+.28*fan);
		p.xz*=1.+fan*(.214+.116*sin(2.*p.z+p.x+clock*3.));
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
		// Map turbulence down two changing slopes instead of painting
		// the same bright spiral from the sea floor to the cloud.
		float phase=.183*point.y-clock*.461;
		uv=vec2(dot(point.xz,vec2(cos(phase),sin(phase))),
			point.y*.69+.316*point.x-.214*point.z);
		height=smoothstep(.9,18.3,point.y);
	}
	vec2 st = uv*vec2(.156,.084);
	vec2 current = vec2(.011,.061)*TIME;
	float swell = texture(foam_map,st-current).g;
	float stream = texture(foam_map,st*vec2(3.22,2.03)-current*2.3+swell*.14).r;
	float foam = texture(foam_map,st*vec2(8.47,6.43)-current*3.7+stream*.29).g;
	float noise = clamp((swell+stream+foam-1.311)*2.67,-.63,.681);
	if (funnel) {
		noise=clamp(.69*noise+.88*(swell-foam)+.12*sin(uv.x+uv.y+2.91*stream),-.634,.684);
	}
	float foam_line = smoothstep(.65,1.02,height+.41*noise);
	float boil = smoothstep(.38,.71,noise+height*.23);
	vec3 deep = vec3(.026,.226,.294);
	vec3 surface = mix(deep,vec3(.189,.654,.657),smoothstep(.062,.925,height+.43*noise));
	surface *= (.929+.433*noise);
	surface *= mix(vec3(1.),vec3(.412,.475,.745),evening);
	vec3 white = mix(vec3(.859,.984,1.),vec3(.631,.679,.831),evening);
	float lace = smoothstep(.06,.87,noise+.267*sin(uv.x*2.1+uv.y*.641+TIME*.53));
	float froth = splash*(funnel ? .253+.63*noise : .23+.648*lace);
	surface = mix(surface,white,clamp(max(froth,(.32+.388*lace)*max(foam_line,boil)),0.,.93));
	vec3 haze = mix(vec3(.694,.799,.786),vec3(.362,.259,.402),evening);
	surface = mix(surface,haze,.78*smoothstep(35.,82.,length(sight)));
	if (funnel) {
		vec3 face=normalize(cross(dFdx(sea_point),dFdy(sea_point))+vec3(.00001));
		vec3 eye=normalize(sight);
		face=faceforward(face,-eye,face);
		float edge=1.-max(.0,dot(face,eye));
		float sun=clamp(dot(face,vec3(-.73,.34,.581)),.0,1.);
		float drench=1.-smoothstep(.32,3.81,point.y-.634*noise);
		vec3 cloud=mix(vec3(.116,.297,.359),vec3(.203,.246,.347),height);
		vec3 plume=mix(cloud,white,clamp(.104+.23*sun+.218*edge+.34*noise+.094*lace,.0,.86));
		float streamer=smoothstep(.064,.551,noise+.18*lace+.116*edge);
		float spray=clamp(.346*streamer+.263*splash+.473*drench,0.,.861);
		surface=mix(plume,white,spray);
		float height_haze=smoothstep(14.17,20.56,point.y+noise*1.78);
		surface=mix(surface,haze,.39*height_haze+.36*smoothstep(39.,81.,length(sight)));
	}
	float blend = smoothstep(.033,2.76,sea_point.y-ripple);
	if (blend < 1.) {
		vec2 flow = sea_point.xz-vec2(.0,distance_run);
		vec3 water = water_surface(sea_point.xz,sight,sea_slope,ripple,flow);
		surface = mix(water,surface,blend);
	}
	ALBEDO = surface;
}
