shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled,depth_draw_never;
uniform float seconds=0.;
varying float opacity;
varying vec3 radiance;

void vertex(){
	float seed=COLOR.a;
	float t=max(0.,seconds-.147*seed);
	float size=max(.039,COLOR.r)*(.78+2.46*t);
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float forward=(.27+seed*.21)*(1.-exp(-3.*t));
	p.xz+=(2.*COLOR.gb-1.)*forward;
	p.y+=.014+(.08+.173*seed)*sin(2.188*t)+.02*t;
	vec3 bill=INV_VIEW_MATRIX[0].xyz*(UV.x-.5)+INV_VIEW_MATRIX[1].xyz*(UV.y-.5);
	p+=bill*size*2.;
	opacity=smoothstep(.0,.125,t)*(1.-smoothstep(.393,1.183,t))*(.351+seed*.219);
	radiance=mix(vec3(.513,.394,.285),vec3(.987,.876,.662),seed);
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.);
}

void fragment(){
	float edge=length(UV*2.-1.);
	float fog=1.-smoothstep(.04,.98,edge);
	ALBEDO=radiance;
	ALPHA=fog*opacity;
}