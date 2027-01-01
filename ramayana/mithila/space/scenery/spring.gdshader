shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// The fish turn under the plane of the pool. Tail movement lags behind
// the spine and the surface highlights follow the same slow current.
uniform sampler2D water : filter_linear_mipmap, repeat_enable;
uniform bool fish=false;
uniform bool jets=false;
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
	vec3 v=normalize(eye);
	if(jets) {
		float pattern=sin(18.84*UV.x+3.841*UV.y+3.17*ripple.x);
		float flow=sin(29.3*UV.y-12.115*TIME+pattern*1.797);
		float glint=smoothstep(.217,.793,pattern+.38*flow);
		ALBEDO=mix(vec3(.169,.427,.462),vec3(1.,.947,.723),glint);
		ALPHA=.614+.237*glint;
	} else if(fish) {
		float shine=.593+.427*cos(44.*uv.y+8.*ripple.y+TIME);
		ALBEDO=COLOR.rgb*(.91+.27*ripple.x+.29*shine)+vec3(.093,.061,.046)*shine;
		ALPHA=1.;
	} else {
		vec2 offset=abs(uv)-vec2(1.047,1.065);
		float d=length(offset)+.017*ripple.x;
		float wave=sin(d*36.17-7.437*TIME+.21*ripple.y);
		float near=1.-smoothstep(.016,.671,d);
		vec2 twist=sign(uv)*offset*wave*near/max(.031,d);
		vec3 n=normalize(vec3(ripple.x*.297+.173*twist.x,1.,ripple.y*.313+.176*twist.y));
		float glint=pow(max(.0,dot(n,normalize(v+vec3(-.43,.76,-.61)))),61.);
		float fresnel=pow(1.-clamp(dot(v,n),.0,1.),3.);
		float border=smoothstep(1.24,1.681,max(abs(uv.x),abs(uv.y)));
		vec2 surface=uv+twist*.04+ripple*.147;
		float tree=sin(surface.x*13.+surface.y*4.41+1.814*ripple.x+.847*TIME);
		float leaf=sin(surface.y*7.131+surface.x*3.819+tree*2.83);
		float reflected=smoothstep(.44,1.02,.76*leaf+.576*tree+.37*ripple.y)*(.187+fresnel);
		float caustic=abs(sin(surface.x*11.631+.673*tree)+cos(surface.y*13.516+.27*leaf));
		float lace=1.-smoothstep(.017,.169+.45*fwidth(caustic),caustic);
		float splash=1.-smoothstep(.046,.131+.056*tree,d);
		splash+=.47*near*smoothstep(.67,1.,wave);
		vec3 base=mix(vec3(.031,.238,.231),vec3(.226,.571,.514),.43+.574*ripple.y);
		vec3 water_light=vec3(.221,.476,.41)*(.267*lace+1.41*splash);
		ALBEDO=base*(1.-.615*border)+vec3(1.,.713,.296)*(glint+.837*reflected)+water_light;
		ALPHA=clamp(.361+.317*fresnel+.173*border+.43*splash,.309,.956);
	}
}
