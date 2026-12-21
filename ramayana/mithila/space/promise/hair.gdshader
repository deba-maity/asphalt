shader_type spatial;
render_mode unshaded,cull_back;
#include "res://mithila/space/promise/lamplight.gdshaderinc"

uniform sampler2D pigment : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D strands : filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec3 undertone = vec3(1.,.879,.767);
uniform float silver_fraction = 0.;
uniform float wind = 1.;
uniform bool combed = false;
varying vec3 across;
varying vec3 flow;
varying vec3 surface;
varying vec3 sight;
varying vec3 twilight;
varying vec3 secondary;

void vertex() {
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	across=MODEL_NORMAL_MATRIX*TANGENT;
	flow=MODEL_NORMAL_MATRIX*BINORMAL;
	surface=normal;
	sight=CAMERA_POSITION_WORLD-p;
	// Individual tips flex in the wake of a turn. Both ends of the small
	// locks have zero weight. The three larger waves use the actual rig.
	float flutter_mask=1.-COLOR.a;
	float wave=TIME*3.7+VERTEX.y*15.3+UV2.x*2.3;
	float ripple=sin(wave)+.31*sin(wave*2.15+.83);
	if (combed && UV2.y< -1.) {
		// All vertices of one tapered section share a displacement.
		// Offsetting along each normal could turn the fine ends inside out.
		UV2.y+=8.;
		float beat=3.26*TIME+UV2.y*.87;
		vec3 sway=vec3(sin(beat)+.28*sin(1.76*beat),-.14*cos(beat),.37*sin(beat-.67));
		VERTEX+=wind*.00418*flutter_mask*sway;
	}else{
		VERTEX+=wind*flutter_mask*.00179*ripple*NORMAL;
	}
	twilight=vec3(1.);
	secondary=vec3(.724,.56,-.405);
	if (sunset>.001) {
		twilight=lit_at_dusk(p,normal,normalize(sight),TIME,.49);
		secondary=normalize(mix(secondary,vec3(-.693,.406,-.603),sunset));
	}
}

// Reflections off the cuticle and the broader copper light carried through
// the fibres have distinct offsets from the tangent. Keep a broad fill
// from the sky, including on the shaded side of the head.
vec2 lobes(vec3 tangent, vec3 n, vec3 view_dir, vec3 light, float rough) {
	vec3 half_dir=normalize(light+view_dir);
	float s=dot(tangent,half_dir);
	float a=s-.071;
	float b=s+.207;
	float direct=dot(n,light);
	float cover=smoothstep(-.27,.66,direct);
	float primary=pow(max(0.,1.-a*a),rough)*cover;
	float transmitted=pow(max(0.,1.-b*b),18.)*(.21+cover*.79);
	return vec2(primary,transmitted);
}

void fragment() {
	vec3 v=normalize(sight);
	vec3 paint=texture(pigment,UV).rgb;
	vec3 grain=texture(strands,UV2).rgb;
	vec3 t=normalize(flow);
	vec3 side=normalize(across);
	vec3 n=normalize(surface);
	n=normalize(n+side*(grain.g-.5)*.91);
	t=normalize(t+n*((grain.b-.5)*.67+.036*sin(UV2.y*15.)));
	vec3 key=normalize(vec3(-.46,.72,.55));
	float facing=max(dot(n,v),0.);
	float light=dot(key,n);
	float edge=pow(1.-min(1.,facing),3.);
	float sky=dot(n,secondary);
	vec2 direct=lobes(t,n,v,key,79.);
	vec2 indirect=lobes(t,n,v,secondary,40.);
	float fibre=clamp((grain.r-.25)*1.6,.0,1.);
	float root=clamp(.33+.72*fibre,.19,1.14);
	// Short hairs emerge gradually from the skin. The crown and curls
	// retain their ordinary occlusion factor in the red channel.
	float temple=smoothstep(.72,.96,COLOR.b-COLOR.g);
	float veil=mix(COLOR.r,.855,temple);
	// Long-wave colour from the profile painting. The fine field follows
	// the physical path of a lock, including on its returning side.
	vec3 base=mix(vec3(.064,.056,.059),paint,.38)*undertone*vec3(.84,.90,.98);
	base*=mix(vec3(.62,.65,.77),vec3(1.02,.97,.951),smoothstep(-.27,.78,light));
	base*=.61+.69*grain.r;
	if(silver_fraction>.0)base=mix(base,vec3(.56,.534,.474)*(.6+.81*grain.r),silver_fraction*smoothstep(.09,.66,grain.b));
	vec3 gloss=vec3(.188,.176,.163)*direct.x+vec3(.113,.064,.046)*direct.y;
	gloss+=vec3(.141,.154,.179)*indirect.x+vec3(.061,.049,.041)*indirect.y;
	gloss+=edge*(vec3(.335,.211,.121)*smoothstep(-.36,.47,light)+vec3(.139,.142,.169)*smoothstep(-.19,.58,sky));
	if (combed) {
		// A combed wave picks up a wider band of window light.
		vec3 broad=normalize(vec3(.41,.66,.63));
		float streak=lobes(t,n,v,broad,34.).x;
		gloss+=vec3(.069,.071,.081)*streak;
		vec3 glints=vec3(.017,.013,.011)*(grain.r-.31);
		base+=glints+vec3(.012,.009,.008)*smoothstep(.0,.67,n.y);
		float roots=COLOR.g*(1.-smoothstep(.0,.194,COLOR.b));
		base+=vec3(.064,.048,.038)*roots*(.763+.51*grain.r);
		gloss*=1.-.714*roots;
	}
	// The outer crown and the oiled waves collect more sky than the
	// locks underneath. Shade the roots while preserving the strand grain.
	float band = smoothstep(-.07,.79,n.y);
	float shell = veil*(.16+.84*veil);
	vec3 camera_axis=INV_VIEW_MATRIX[0].xyz;
	vec3 bounce_dir=normalize(.647*cross(camera_axis,vec3(.0,1.,.0))-.704*camera_axis+vec3(.0,.455,.0));
	float card_glint=lobes(t,n,v,bounce_dir,48.).x;
	gloss+=vec3(.17,.149,.137)*card_glint*(.31+.69*band);
	// Pick up the rear key along strands, with warm transmission on the
	// outer curls and a cooler secondary reflection towards the canopy.
	vec3 tracing=normalize(.766*camera_axis-.576*INV_VIEW_MATRIX[2].xyz+vec3(.0,.48,.0));
	vec2 catchlight=lobes(t,n,v,tracing,39.);
	float sunward=smoothstep(-.38,.82,dot(n,tracing));
	float silky=.63+.74*grain.g;
	gloss+=sunward*silky*(vec3(.34,.22,.147)*catchlight.x+vec3(.17,.084,.048)*catchlight.y);
	gloss+=vec3(.345,.233,.131)*sunward*edge*(.62+.87*grain.r);
	gloss+=vec3(.037,.047,.069)*band*band*grain.b;
	vec3 crown = vec3(.037,.028,.023)*band*(.33+.67*root);
	vec3 fringe=vec3(.439,.248,.155)*(.72+.33*smoothstep(-.45,.9,light));
	ALBEDO=twilight*((base+crown)*veil+gloss*root*shell+temple*fringe*COLOR.r);
}
