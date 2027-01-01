shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://mithila/space/scenery/sea.gdshaderinc"

varying vec3 at_sea;
varying vec3 slope;
varying float crest;

void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float wide=max(.0,abs(p.x)-54.);
	p.x+=sign(p.x)*wide*wide*.172;
	// Keep the short waves against the rock. Fall away to the horizon
	// without spending the close bank's triangle density out at sea.
	float row=max(.0,-p.z-18.62);
	float t=row/179.4;
	p.z=-18.62-row*(.307+.693*t*t);
	vec3 gradient;
	vec2 swell=p.xz+.46*vec2(cos(.49*p.z-clock*.37),sin(.39*p.x+clock*.22));
	crest=tide_at(swell,gradient);
	p.y=-5.27+.793*crest;
	slope=vec3(gradient.x*.793,1.,gradient.z*.793);
	VERTEX+=p-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	at_sea=p;
}

void fragment(){
	vec2 p=at_sea.xz;
	vec3 sight=CAMERA_POSITION_WORLD-at_sea;
	vec2 current=clock*vec2(.041,-.061);
	float chop=texture(foam_map,p*vec2(.127,.348)+current).g-.443;
	float pullback=texture(foam_map,p*vec2(.044,.108)-current*.57).g-.423;
	float run=.492*crest+2.98*chop+2.02*pullback;
	vec3 water=water_surface(p,sight,slope,run,p);
	// Shallow turquoise water and short lines of surf split around each
	// of the stacks on the approach to the channel.
	float foot=-p.y-21.31+1.21*sin(.287*p.x)+.82*cos(.641*p.x);
	foot=min(foot,length((p-vec2(-4.17,-31.94))*vec2(.772,1.))-3.17);
	foot=min(foot,length((p-vec2(26.41,-28.96))*vec2(.813,1.))-3.78);
	foot=min(foot,length((p-vec2(6.49,-57.23))*vec2(.681,1.))-2.48);
	foot=min(foot,length((p-vec2(33.19,-53.32))*vec2(.781,1.))-4.68);
	vec2 drift=vec2(.077,-.118)*clock;
	float wave=texture(foam_map,p*vec2(.207,.361)-drift).g-.433;
	float salt=texture(foam_map,p*vec2(.583,.866)+drift*.87).g-.419;
	float swash=foot+2.37*wave-.55*crest-.13*sin(p.x*2.78+clock)+.963*run;
	float rim=1.-smoothstep(.15,1.32,abs(swash-.57));
	float outside=1.-smoothstep(.13,.83,abs(swash-2.18+.512*sin(clock*1.37)));
	float lace=smoothstep(-.123,.137,wave+salt*.97+crest*.177);
	float shallows=1.-smoothstep(.1,6.,foot);
	vec3 reef=mix(vec3(.132,.631,.591),vec3(.121,.296,.379),evening);
	vec3 foam=mix(vec3(.81,.957,.89),vec3(.462,.496,.63),evening);
	water=mix(water,reef,.515*shallows);
	water=mix(water,foam,.571*shallows*smoothstep(.16,.534,run));
	water=mix(water,foam,min(.921,(rim+.46*outside)*(.201+.81*lace)));
	water*=.613+.387*smoothstep(-1.41,1.78,foot);
	vec3 haze=mix(vec3(.755,.824,.854),vec3(.304,.253,.394),evening*.796);
	ALBEDO=mix(water,haze,smoothstep(46.,108.,length(sight)));
}
