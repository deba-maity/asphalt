shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// Pin the top corners to the actors' moving palms. The hanging section
// slackens and pleats when the two corners come together during the handover.
uniform sampler2D brocade : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 near_hand=vec3(-.5,1.27,.3);
uniform vec3 far_hand=vec3(.5,1.27,.3);
uniform float breath=.0;
uniform float fold=.0;
uniform float chosen=-1.;
uniform float gleam=.0;
uniform bool cushion=false;
varying vec3 warmth;
varying float light;

vec3 drape(vec2 uv){
	float u=uv.x;
	float v=uv.y;
	float sag=sin(3.14159265*u);
	vec3 p=mix(near_hand,far_hand,u);
	float roll=dot(vec2(u,v),vec2(15.9,2.81))+.47*breath;
	float wave=sin(24.41*u-1.91*v+.62*breath)+.74*sin(roll);
	float crease=sin(51.18*u+sin(v*4.7+breath*.21)+v*2.03);
	float ripple=(.006+.017*v)*wave+.008*crease;
	p.z+=ripple*(sag+v*.53)+(.176*fold+.016)*sag-.031*v;
	p.x+=.016*sin(roll*.46)*v+.027*sin(u*22.)*fold*v;
	p.y-=.523*v+(.061+.082*fold)*sag-.017*v*sin(roll)-.012*sin(roll*.52)*v;
	return p;
}

void vertex(){
	vec3 n;
	if(cushion){
		n=vec3(0.,.74,.673);
	}else{
		vec3 p=drape(UV);
		vec3 du=drape(UV+vec2(.003,0.))-p;
		vec3 dv=drape(UV+vec2(0.,.004))-p;
		n=normalize(cross(dv,du));
		VERTEX=p;
	}
	vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 view=normalize(CAMERA_POSITION_WORLD-world);
	n=normalize(MODEL_NORMAL_MATRIX*n);
	if(dot(n,view)<0.)n=-n;
	vec3 sun=normalize(vec3(-.61,.72,.45));
	float lit=smoothstep(-.54,1.,dot(n,sun));
	warmth=mix(vec3(.48,.36,.44),vec3(1.27,1.12,.94),lit);
	float shine=pow(max(dot(normalize(view+sun),n),0.),37.);
	light=shine*.53+.04*lit;
}

void fragment(){
	vec2 uv=UV;
	if(cushion)uv.x=(chosen+uv.x)/3.;
	vec3 stitches=texture(brocade,uv).rgb;
	float z=distance((uv-vec2((chosen+.5)/3.,.5))*vec2(2.,1.),vec2(.0));
	float glint=gleam*(1.-smoothstep(.11,.38,z));
	float metal=clamp(.21*stitches.x+.94*stitches.y-.06,0.,1.);
	vec3 shine=vec3(1.,.806,.474)*(light+.352*glint)*metal;
	ALBEDO=stitches*warmth*(.96+.127*glint)+shine;
}
