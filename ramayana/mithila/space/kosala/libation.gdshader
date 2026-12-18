shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform float clock=0.;
varying vec3 tint;
varying float cover;

void vertex(){
	// The narrow stream falls faster toward the river and breaks up.
	float s=max(.0,-VERTEX.y);
	float drop=smoothstep(.017,.198,s);
	float phase=clock*23.9-sqrt(s+.03)*20.;
	float drift=.712+.223*sin(phase)+.146*cos(1.6*phase);
	if(drop>.0){
		VERTEX.xz*=mix(.98,drift,drop);
		VERTEX.xz+=vec2(.0031*sin(phase*.65),.004*cos(phase)+.021)*drop;
	}
	vec3 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 ray=normalize(CAMERA_POSITION_WORLD-pos);
	vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	float edge=1.-abs(dot(n,ray));
	float spec=pow(max(.0,dot(reflect(-ray,n),normalize(vec3(-.46,.737,.39)))),14.);
	float wave=sin(clock*4.+pos.x*89.+pos.z*61.);
	float gleam=pow(clamp(edge,.0,1.),2.)+.78*spec+.167*max(.0,wave);
	tint=mix(vec3(.131,.373,.419),vec3(.937,.974,1.),min(1.,.193+gleam+.073*wave));
	cover=clamp(.292+.58*gleam+.127*drop,.24,.94);
}

void fragment(){
	ALBEDO=tint;
	ALPHA=cover;
}
