shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec3 gold : source_color = vec3(1.0,.79,.36);
uniform float power = .0;
uniform float seed = .0;
uniform bool mirror = false;
void fragment(){
	vec2 p=UV*2.-1.;
	if (mirror) {
		p.x+=sin(p.y*52.+TIME*4.)*.075+sin(p.y*133.-TIME*2.)*.041;
		float edge=1.-smoothstep(.81,.92,max(abs(p.y),abs(p.x)));
		float band=smoothstep(.57,.72,abs(p.x));
		float drop=sin(67.*p.y+seed*14.+TIME*1.5);
		ALBEDO=mix(gold,vec3(.97,.75,.39),band);
		ALPHA=edge*(.53+.14*drop+.05*sin(182.*p.y-TIME*2.0));
	} else {
		float r=length(p);
		float a=atan(p.y,p.x+.00001);
		float edge=1.-smoothstep(.89,.94,r);
		float outer=1.-smoothstep(.008,.046,abs(r-.84));
		float flare=.31+.39*pow(abs(cos(4.*a)),1.6);
		float lotus=1.-smoothstep(.024,.052,abs(flare-r));
		float mote=smoothstep(.64,.69,r)*(1.-smoothstep(.75,.80,r))*step(.014,cos(24.*a));
		float ring=max(outer,max(mote,lotus));
		vec3 base=mix(vec3(.052,.146,.148),gold,.215+.34*power);
		ALBEDO=mix(base,gold*(1.0+.34*power),ring)+vec3(.12)*exp(-6.*r*r)*power;
		ALPHA=edge*mix(.84,.99,ring);
	}
}