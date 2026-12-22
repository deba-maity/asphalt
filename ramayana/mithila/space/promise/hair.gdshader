shader_type spatial;
render_mode unshaded,cull_back;
#include "res://mithila/space/promise/lamplight.gdshaderinc"

uniform sampler2D pigment : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D strands : filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec3 undertone = vec3(1.,.879,.767);
uniform float silver_fraction = 0.;
uniform float wind = 1.;
uniform bool combed = false;
uniform bool temple_curls = false;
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
		if(temple_curls){
			// The short and long locks take different arcs. Use the
			// centreline parameter so all vertices in a ring move together.
			float turn=UV.y*9.56+.37*sin(1.86*TIME+UV.y);
			float bend=smoothstep(.095,.544,flutter_mask);
			vec3 wavelet=vec3(.0036*sin(turn),.00089*cos(turn),.0043*cos(turn));
			VERTEX+=wavelet*bend;
		}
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
	// Two sizes of grouping run along each bent lock. The staggered
	// second sample breaks up the uniform parallel ridges of the comb.
	// Keep gradients outside the branch so the strands filter cleanly
	// as the camera pulls back from a portrait to the chase camera.
	vec2 clump_uv=UV2*vec2(.417,.639)+vec2(.375,.127);
	vec2 du=dFdx(clump_uv);
	vec2 dv=dFdy(clump_uv);
	vec3 clump=vec3(.5);
	float resolve=1.-smoothstep(.011,.056,max(length(du),length(dv)));
	// Follow the parting with a broader, filtered change in direction.
	// One displaced highlight spans several strands. It fades before
	// those strands become subpixel at the action camera distance.
	float fibres=0.;
	if(!combed || temple_curls){
		clump=textureGrad(strands,clump_uv,du,dv).rgb;
		// Rebuild a frame after the hair rig bends at the nape.
		t=normalize(t-n*dot(t,n));
		side=normalize(side-n*dot(n,side)-t*dot(t,side));
		n=normalize(n+side*(clump.g-.5)*.493*resolve);
		fibres=(clump.r-.48)*resolve;
		float angle=.077*sin(17.6*clump_uv.x+4.1*clump_uv.y)*resolve;
		t=normalize(t+(.24*side+.488*n)*(clump.b-.5)*resolve+n*angle);
	}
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
		if(temple_curls){
			// Keep the larger colour bands on the combed parting as it
			// turns into the light. Thin temple curls are warmer in shadow.
			base*=vec3(1.084,1.018,.967)*(.99+.68*fibres);
			gloss*=vec3(.937,.858,.776)*(.96+.79*fibres);
			float wave_light=lobes(t,n,v,secondary,23.).x;
			float moving=smoothstep(.079,.53,1.-COLOR.a);
			vec3 glaze=vec3(.129,.082,.056)*(.41+.96*grain.r);
			gloss+=glaze*(wave_light+.253*streak)*(.62+.47*moving);
			base+=vec3(.079,.054,.039)*moving*(.4+.6*grain.r);
		}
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
	vec3 incident=twilight;
	if(!combed) {
		float streaks=fibres;
		float scatter=dot(n,tracing);
		// A cool, wide reflection from above and fine amber filaments
		// seen through the backlit perimeter. A stronger accumulation of
		// light at glancing angles gives dark hair a softer silhouette.
		float light_band=1.-smoothstep(.083,.458,abs(t.y+.197*t.z));
		float loft=band*(.44+.56*light_band);
		vec3 sky_fill=vec3(.056,.064,.081)*loft;
		float centre=dot(t,normalize(.742*tracing+v))+.109;
		float line=exp2(-135.*centre*centre);
		float backlit=smoothstep(-.465,.54,scatter);
		float through=backlit*(line*.49+edge*.51);
		vec3 amber=vec3(.258,.164,.084)*through*(.62+grain.r);
		float separation=.982+1.03*streaks;
		// The edge of an overlapping lock has several fine reflections,
		// while the valley between the locks stays dark and cool.
		float sheen=.86+.27*smoothstep(.19,.74,grain.r);
		vec3 scatter_fill=vec3(.015,.019,.027)*(.44+.56*band)*separation;
		base*=vec3(1.115,1.048,.934)*separation;
		crown*=vec3(1.06,1.,.946);
		gloss*=(.68+.335*root)*vec3(.98,.96,.911)*(.91+1.23*streaks);
		gloss+=sky_fill*sheen+amber*separation+scatter_fill;
		root=clamp(root+.044+.31*streaks,.27,1.15);
		shell=veil*(.39+.61*veil);
		incident=mix(twilight,twilight*vec3(1.115,1.056,.914),sunset*.66);
	}
	if(temple_curls) {
		// The parting on the uncovered crown carries a half-blue
		// marker. Taper its visible scalp into the auburn roots.
		float part=smoothstep(.221,.495,COLOR.b)*(1.-smoothstep(.5,.668,COLOR.b));
		part*=smoothstep(.49,.949,COLOR.g);
		float warmth=.88+.24*grain.r+.56*fibres;
		vec3 scalp=vec3(.561,.311,.176)*(.79+.27*warmth);
		base=mix(base+vec3(.011,.006,.004)*warmth,scalp,part);
		// Keep broad highlights but compress bright edge reflections
		// on locks that only cover a fraction of a screen pixel.
		// A ribbon of sky across the curved crown breaks into smaller
		// reflections on the layered waves above the ears.
		float curve=dot(t,normalize(v+key));
		float sweep=exp2(-28.*curve*curve)*smoothstep(-.53,.63,light);
		float threads=.64+.56*grain.r+.93*fibres;
		gloss+=vec3(.097,.087,.105)*sweep*threads;
		base+=vec3(.021,.012,.009)*smoothstep(-.17,.48,n.y)*threads;
		vec3 cuticle=gloss*vec3(1.14,1.025,.952);
		gloss=cuticle*(.92-.68*part)/(vec3(1.)+1.74*cuticle);
		fringe*=vec3(.64,.68,.78);
		// The inside of each overlapping lock reflects the adjoining hair.
		// Limit the darkest grooves so the fringe reads as one hairline.
		float coat=smoothstep(.10,.71,COLOR.r);
		veil=mix(veil,.61+.33*veil,.76*coat);
		shell=.32+.68*shell;
		root=.56+.49*root;
		base=mix(base,vec3(.067,.048,.049)*(.8+.37*grain.r),.38*(1.-part));
		gloss*=vec3(.83,.82,.84);
		gloss+=vec3(.013,.014,.019)*sweep*coat;
		crown*=.75;
	}
	ALBEDO=incident*((base+crown)*veil+gloss*root*shell+temple*fringe*COLOR.r);
}
