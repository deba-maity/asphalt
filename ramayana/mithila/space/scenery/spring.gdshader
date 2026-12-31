shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// The fish turn under the plane of the pool. Tail movement lags behind
// the spine and the surface highlights follow the same slow current.
uniform sampler2D water : filter_linear_mipmap, repeat_enable;
uniform bool fish=false;
varying vec3 at;
varying vec3 eye;

void vertex() {
	vec3 p=VERTEX;
	if (fish) {
		float phase=float(INSTANCE_ID)*2.399;
		float angle=phase+TIME*(.41+.073*cos(phase));
		vec2 radius=vec2(.887+.316*sin(phase),.967+.146*cos(phase));
		vec2 forward=normalize(radius*vec2(cos(angle),-sin(angle)));
		float bend=sin(TIME*7.84+phase+11.41*p.z);
		p.x+=bend*.12*smoothstep(.03,.32,-p.z);
		p.xz=radius*vec2(sin(angle),cos(angle))+forward*p.z+vec2(forward.y,-forward.x)*p.x;
		p.y+=.006*cos(2.*angle);
	}
	at=p;
	eye=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(p,1.)).xyz;
	VERTEX=p;
}

void fragment() {
	vec2 uv=at.xz;
	vec2 ripple=texture(water,uv*.49+TIME*vec2(.044,-.024)).rg
		-texture(water,uv*.329-TIME*vec2(.037,.014)).gr;
	if(fish) {
		ALBEDO=COLOR.rgb*(.93+.27*ripple.x+.137*cos(44.*uv.y+8.*ripple.y+TIME));
		ALPHA=1.;
	} else {
		vec3 n=normalize(vec3(ripple.x*.361,1.,ripple.y*.371));
		vec3 v=normalize(eye);
		float glint=pow(max(.0,dot(n,normalize(v+vec3(-.43,.76,-.61)))),61.);
		float fresnel=pow(1.-clamp(dot(v,n),.0,1.),3.);
		float border=smoothstep(1.24,1.681,max(abs(uv.x),abs(uv.y)));
		float leaf=sin(uv.x*13.+uv.y*4.41+5.*ripple.x+TIME);
		float reflected=smoothstep(.349,.741,ripple.y+leaf*.36)*fresnel;
		ALBEDO=mix(vec3(.031,.251,.239),vec3(.249,.536,.484),.51+.416*ripple.y);
		ALBEDO=ALBEDO*(1.-.641*border)+vec3(1.,.669,.289)*(glint+.711*reflected);
		ALPHA=.436+.296*fresnel+.173*border;
	}
}
