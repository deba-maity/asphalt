shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

#include "res://mithila/space/promise/guest_motion.gdshaderinc"

uniform sampler2D portrait : source_color, filter_linear_mipmap, repeat_disable;
uniform float house_clock = 0.0;
uniform float solemn = 0.0;
uniform bool directed = false;
uniform bool mithila = false;
uniform float twilight = 0.0;
uniform vec3 attention = vec3(.0,-2.,.0);
uniform float turn_limit = 1.;
uniform vec3 silks[15];
uniform int trade;
uniform float recollection = -1.;
varying vec3 paint;
varying vec3 reflection;
varying vec3 collar;
varying flat float cloth_type;
varying flat vec2 family;

// Midpoint of the two corneal caps on each of the seven generated
// visitors, in the first pose before the look and walk layers. Use the
// same landmark on both meshes so nobody changes shape at a distance.
const vec3 EYES[7]=vec3[7](
	vec3(-.068,1.617,.135),vec3(.006,1.627,.135),vec3(.006,1.616,.163),
	vec3(.014,1.620,.147),vec3(-.047,1.625,.136),vec3(-.057,1.621,.136),
	vec3(.008,1.627,.133)
);

#include "res://mithila/space/ensemble/visitors.gdshaderinc"

// Keep walking style, portrait landmarks and the seven original trade
// meshes. The same seed travels between high and low detail instances.
int visitor_profile(float seed){
    if(seed<.42)return trade;
    if(trade==0 && solemn<.5)return VAR_STALLKEEPER;
    if(trade==1)return VAR_WATERBEARER;
    if(trade==3 && mithila)return VAR_GARLANDMAKER;
    if(trade==4)return mithila?VAR_BANNERBEARER:VAR_GATESENTRY;
    if(trade==5 && solemn>.5 && twilight>.5)return VAR_WEDDINGPRIEST;
    if(trade==6 && !mithila)return VAR_REFUGEE;
    return trade;
}

void likeness(vec3 rest,float seed,inout vec3 point,inout vec3 normal){
	vec3 d=rest-EYES[trade];
	// Keep the staff, trays and greeting hands outside the sculpt.
	float head=(1.-smoothstep(.098,.142,abs(d.x)))*smoothstep(-.137,-.094,d.y);
	float skin=head*smoothstep(-.099,-.036,d.z);
	float width=fract(seed*11.71+.039)*2.-1.;
	float height=fract(seed*7.191+.813)*2.-1.;
	float bridge=fract(seed*19.347+.49)*2.-1.;
	vec4 form=GUEST_BONE[visitor_profile(seed)];
    width=.59*width+.74*form.x;
    height=.56*height+.65*form.y;
    bridge=.47*bridge+.81*form.z;
    float jaw=smoothstep(-.11,-.088,d.y)*(1.-smoothstep(-.07,-.035,d.y));
	float cheek=smoothstep(-.071,-.032,d.y)*(1.-smoothstep(-.027,-.006,d.y));
	float centre=1.-smoothstep(.009,.028,abs(d.x));
	float nose=smoothstep(-.054,-.042,d.y)*(1.-smoothstep(-.039,-.003,d.y));
	vec2 fit=skin*vec2(.107*width*jaw-.047*height*cheek+.052*bridge*centre*nose,
		height*.065*(1.-smoothstep(-.039,.0,d.y)));
	point.xy+=d.xy*fit;
	point.z+=skin*(.0046*bridge*centre*nose+.0023*height*cheek+.0031*width*jaw);
	normal.xy/=1.+fit;
    point.z+=skin*(.0029*form.w*jaw+.0019*form.y*cheek);
    point.x+=skin*.025*d.x*cheek*form.y;
	float sweep=fract(seed*14.357+.71)*2.-1.;
	if(trade==1 || trade==2){
		// A low broad wrap or taller tilted folds. The lowest turn stays
		// seated against the temple. Carry the little contrasting hem too.
		float knot=head*smoothstep(.038,.135,d.y);
		vec2 crown=knot*vec2(.086*width,-.067*width);
		point.xz+=vec2(d.x,d.z+.092)*crown;
		point.y+=knot*(.019*height+.123*d.x*sweep);
		point.x+=knot*.008*sweep;
		normal.xz/=1.+crown;
	}else if(trade==4 || trade==5){
		float hair=head*smoothstep(.064,.145,d.y);
		point+=hair*vec3(.014*sweep,.011+.017*height,.012*width);
	}else{
		// Flower garlands, the bun and the edge of the veil move together.
		float coil=head*(1.-smoothstep(-.169,-.108,d.z));
		coil*=smoothstep(-.045,.021,d.y);
		point+=coil*vec3(.013*sweep,.016*height,.009*width);
	}
}

vec3 decode_normal(float value) {
	float compact_normal=mod(value,65536.);
	vec2 xy=(vec2(mod(compact_normal,256.),floor(compact_normal/256.))-vec2(128.))/127.;
	vec3 v=vec3(xy,1.-abs(xy.x)-abs(xy.y));
	v.xy-=sign(xy)*max(0.,-v.z);
	return normalize(v);
}

// Monotone cubic tangents keep a folded hand from overshooting contact.
vec3 slope(vec3 a,vec3 b) {
	return sign(a)*step(vec3(0.),a*b)*min(.41*abs(a+b),1.75*min(abs(a),abs(b)));
}


// The forward foot stays in place in world space during support. A short
// swing recovers the length of the step, clearing the toe before contact.
vec3 stride(float p) {
	float swing=clamp((p-.54)/.46,0.,1.);
	float up=sin(3.141593*swing);
	return vec3(.27-p+smoothstep(.0,1.,swing),up*(.079-.026*swing),up);
}
void travel(float weight,float cycle,float wave,vec4 mask,inout vec3 v,inout vec3 normal) {
	vec3 foot=mix(stride(fract(cycle+.5)),stride(cycle),mask.r);
	float leg=mask.g;
	float ankle=mask.a;
	float arm=mask.b;
	float carry=smoothstep(.36,.99,v.y);
	float high=smoothstep(.91,1.49,v.y);
	float beat=cos(12.56637*cycle);
	float step_side=sin(6.283185*cycle);
	float across=.028*step_side;
	float loaded=(trade==0||trade==1||trade==2)?1.:0.;
	float turn=wave*(.149*high-.074*carry)*(1.-.54*loaded);
	vec3 d=vec3(across*carry-turn*v.z,.017*(1.-beat)*carry,turn*v.x);
	// Keep the arms near a carried vessel. Its weight shifts the body
	// over the supporting leg and damps the bounce at the shoulders.
	d.y-=loaded*.026*high;
	d.x+=loaded*.014*step_side*high;
	d.z+=high*(.042-.072*loaded-.017*beat);
	// Keep the stance narrower in motion, letting the fabric swing
	// across the two legs rather than splitting down the middle.
	d.x-=leg*v.x*.277;
	d.z+=leg*foot.x+leg*(1.-ankle)*.079*foot.z;
	d.y+=leg*foot.y+ankle*(v.z+.016)*(.12*(1.-foot.z)*foot.x-.28*foot.z);
	d.z-=arm*wave*sign(v.x)*(.164-.136*loaded);
	d.y+=arm*wave*wave*.021;
	v+=weight*d;
	normal.xz+=weight*turn*vec2(-normal.z,normal.x);
	normal.yz+=weight*leg*(.42*foot.x-.23*foot.z)*vec2(normal.z,-normal.y);
}

void vertex() {
	vec3 rest=VERTEX;
	vec2 bits=round(UV/16.);
	UV-=bits*16.;
	bits/=127.;
	vec4 gait=vec4(bits.x,max(bits.y,.0),max(-bits.y,.0),1.-smoothstep(.021,.391,VERTEX.y));
	collar=vec3(CUSTOM0.w,CUSTOM1.w,CUSTOM2.w);
	float young=step(1.099,INSTANCE_CUSTOM.a);
	float seed=fract(INSTANCE_CUSTOM.a);
    int profile_id=visitor_profile(seed);
	float now=local_time(house_clock,seed);
	float moving=INSTANCE_CUSTOM.b;
	float cycle=INSTANCE_CUSTOM.g;
	float wave=cos(6.283185*cycle);
	float strain=anticipation(recollection,seed);
	float dye_slot=INSTANCE_CUSTOM.r*15.;
	float welcome=clamp((fract(dye_slot)-.063)/.866,0.,1.);
	float t=work_cycle(now,solemn,seed,moving,wave,strain,trade,welcome);
	float phase=3.*t;
	// Each frame contains a complete skinned pose. Smooth starts and stops,
	// with tangent continuity through the middle two samples.
	float a=clamp(phase,0.,1.);
	float b=clamp(phase-1.,0.,1.);
	float c=clamp(phase-2.,0.,1.);
	vec3 pose=CUSTOM0.xyz*a*a*(3.-2.*a);
	pose+=(CUSTOM1.xyz-CUSTOM0.xyz)*b*b*(3.-2.*b);
	pose+=(CUSTOM2.xyz-CUSTOM1.xyz)*c*c*(3.-2.*c);
	vec3 velocity=CUSTOM1.xyz-CUSTOM0.xyz;
	pose+=slope(CUSTOM0.xyz,velocity)*(a*a*(a-1.)+b*(1.-b)*(1.-b));
	pose+=slope(velocity,CUSTOM2.xyz-CUSTOM1.xyz)*(b*b*(b-1.)+c*(1.-c)*(1.-c));
	VERTEX+=pose;
	float tick=mod(now+seed*13.7,3.6+1.93*seed);
	float blink=smoothstep(.0,.069,tick)*(1.-smoothstep(.076,.195,tick));
	vec2 bytes=floor(UV2/65536.);
	float lid=bytes.x+256.*bytes.y;
	vec3 offset=vec3(mod(lid,16.)-8.,mod(floor(lid/16.),128.)-64.,floor(lid/2048.)-16.);
	float after=attention.y-.042-.161*seed;
	float shock=smoothstep(.0,.114,after)*(1.-smoothstep(.114,.61,after));
	float settle=smoothstep(.206,.432,after)*(1.-smoothstep(.448,1.34,after));
	blink=max(blink,smoothstep(.0,.049,after)*(1.-smoothstep(.072,.22,after)));
	VERTEX+=blink*offset/vec3(3450.,4700.,2400.);
	// Scale the young spectator’s cranium separately from the torso.
	float crown=young*smoothstep(1.367,1.518,rest.y);
	VERTEX.xz*=1.+.166*crown;
	VERTEX.y+=.128*(VERTEX.y-1.408)*crown;
	float upper=smoothstep(.82,1.42,VERTEX.y);
	VERTEX.y+=upper*(sin(1.724*now)*.0046-.021*shock+.004*settle);
	VERTEX.z+=upper*(-.061*shock+.014*settle)*(1.18-.37*seed);

	// Keep an orbit or reverse angle clear of a nearby spectator.
	vec3 mark=MODEL_MATRIX[3].xyz+vec3(0.,1.3,0.);
	vec3 to_guest=mark-CAMERA_POSITION_WORLD;
	float distance_fwd=dot(to_guest,-INV_VIEW_MATRIX[2].xyz);
	vec3 off_axis=to_guest+INV_VIEW_MATRIX[2].xyz*distance_fwd;
	bool blocked=length(to_guest)<.69;
	// Leave the child in Sita’s reverse shot. Keep other bystanders clear of the lens.
	if(directed&&young<.5&&distance_fwd<3.24&&distance_fwd>-.2&&length(off_axis)<.80)blocked=true;

	vec3 middle=decode_normal(UV2.x);
	vec3 last=decode_normal(UV2.y);
	vec3 axis=mix(mix(NORMAL,middle,t),mix(middle,last,t),t);
	// A continuous fitting around each torso and head. Apply the same
	// cut to skin, silks, hair and anything held in the hands. Leave the
	// planted feet and the watchman's staff at their original marks.
	float years=fract(seed*3.971+.397*float(trade));
	family=vec2(years,fract(seed*13.719+.316));
	if(mithila){
		if(rest.y>1.47 && abs(rest.x)<.232)likeness(rest,seed,VERTEX,axis);
		float stock=fract(seed*8.129)-.5;
		float build=fract(seed*5.331+.21)-.5;
		float hip=smoothstep(.31,.87,VERTEX.y)*(1.-smoothstep(.957,1.236,VERTEX.y));
		float chest=smoothstep(.88,1.247,VERTEX.y)*(1.-smoothstep(1.353,1.498,VERTEX.y));
		float skull=smoothstep(1.451,1.581,VERTEX.y);
		float width=stock*(.158*hip+.152*chest)+.139*build*skull;
		float girth=stock*(.21*hip+.117*chest)-.086*build*skull;
		float profile=1.-smoothstep(.142,.257,length(VERTEX.xz));
		if(trade==4){
			width*=profile;
			girth*=profile;
		}
		vec2 cut=1.+vec2(width,girth);
		VERTEX.xz*=cut;
		axis.xz/=cut;
	}
	// A passer-by holds the eye for a moment. Turn on a flexible neck
	// instead of pivoting the whole person on the floor.
	if(VERTEX.y>1.385){
		vec2 approach=attention.xz-mark.xz;
		float distance_sq=dot(approach,approach);
		vec2 toward=approach*inversesqrt(max(distance_sq,.026));
		float glance=(1.-solemn)*(1.-smoothstep(1.8,16.,distance_sq));
		glance*=smoothstep(-.38,.33,dot(toward,MODEL_MATRIX[2].xz));
		float notice=.5+.5*sin(.997*now+seed*19.);
		glance*=smoothstep(.14,.84,notice)*smoothstep(.1,.34,seed);
		float yaw=.112*sin(.81*now)+glance*.544*dot(toward,MODEL_MATRIX[0].xz);
		float tilt=.069*shock-.065*settle+.023*sin(1.41*now+seed);
		// The reader checks the leaves. Others look at what they hold
		// or at a neighbour, returning briefly to the approaching player.
		float inspect=trade==2?.233:((trade==0||trade==5)?.106:.046);
		tilt+=inspect*(1.-moving)*(1.-max(glance,welcome))*(.3+.7*t)+.09*strain;
		tilt+=welcome*(trade==3?.15:(trade==4?.086:-.069));
		float weight=smoothstep(1.385,1.535,VERTEX.y)*turn_limit;
		weight*=1.-smoothstep(.151,.266,length(VERTEX.xz));
		// Small-angle rotation in the visitor's own axes.
		vec2 angular=vec2(yaw,tilt)*weight;
		vec2 cc=cos(angular);
		vec2 ss=sin(angular);
		mat2 about_y=mat2(vec2(cc.x,-ss.x),vec2(ss.x,cc.x));
		mat2 about_x=mat2(vec2(cc.y,ss.y),vec2(-ss.y,cc.y));
		vec3 base_neck=vec3(.0,1.493,-.016);
		vec3 delta=VERTEX-base_neck;
		delta.xz=about_y*delta.xz;
		delta.yz=about_x*delta.yz;
		VERTEX=base_neck+delta;
		axis.xz=about_y*axis.xz;
		axis.yz=about_x*axis.yz;
	}
	if(moving>.0)travel(moving,cycle,wave,gait,VERTEX,axis);
	// Individual weight changes are felt at the hips and shoulder line,
	// with no sliding of the planted feet or the pole.
	float support=(1.-moving)*smoothstep(.17,1.,VERTEX.y);
	if(trade!=4){
		VERTEX.x+=support*.031*sin(.781*now+seed*7.6);
		VERTEX.z+=support*(.019*cos(.869*now)+.094*strain);
		float bow=welcome*support*(trade==3?.143:(trade==6?.084:.035));
		VERTEX.yz+=vec2(-VERTEX.z,VERTEX.y-.861)*bow;
		axis.yz+=vec2(-axis.z,axis.y)*bow;
	}
	vec3 n=normalize(MODEL_NORMAL_MATRIX*axis);
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 v=normalize(CAMERA_POSITION_WORLD-p);
	vec3 sun=normalize(vec3(-.364,.743,.561));
	vec3 fire=normalize(vec3(-p.x,1.07-p.y,-p.z-1.25));
	float key=smoothstep(-.53,.88,dot(n,sun));
	float lamp=clamp(dot(n,fire)*.72+.28,0.,1.);
	float facing=clamp(dot(n,v),0.,1.);
	vec3 sky=mix(vec3(.524,.414,.351),vec3(.777,.791,.893),.5+.5*n.y);
	vec3 light=mix(sky,vec3(1.207,1.13,1.052),key);
	vec3 evening=vec3(.604,.637,.723)+vec3(.583,.288,.116)*lamp;
	light=mix(light,evening,twilight);
	vec3 dye=silks[int(clamp(floor(dye_slot),0.,14.))];
	vec3 companion=dye;
	if(mithila){
		// Offset within the existing fifteen-dye palette. An ochre skirt
		// can travel with indigo, madder or a lighter shoulder cloth.
		int pair=int(mod(floor(dye_slot)+4.+floor(family.y*8.),15.));
		companion=silks[pair];
		if(solemn>.5)companion=mix(companion,vec3(.694,.514,.267),.19);
	}
	vec3 base=COLOR.rgb;
	cloth_type=floor(COLOR.a*8.+.5);
	if(cloth_type>4.5) {
		vec3 accent=mix(mix(vec3(.143,.173,.217),dye.brg,.465),dye,.227);
		vec3 pigment=cloth_type==6.?accent:dye;
		if(mithila && cloth_type!=7.){
			float match=cloth_type==5.?.18:(cloth_type==6.?.12:.39);
			pigment=mix(companion,pigment,match);
		}
		float match_weight=.31+.16*family.y;
        vec3 guest_weave=cloth_type==7.?GUEST_TINT[profile_id]:GUEST_WRAP[profile_id];
        pigment=mix(pigment,guest_weave,match_weight);
        base*=pigment;
		base=base*.905+vec3(.046,.023,.019);
	}else if(cloth_type>3.5){
		base*=mix(vec3(.891,.74,.61),vec3(1.,.971,.914),seed);
        base*=mix(vec3(1.),GUEST_GEM[profile_id],.23*step(.82,fract(UV.y*11.)));
	}else if(cloth_type<1.5){
		base*=mix(vec3(.83,.799,.823),vec3(1.071,1.094,1.128),seed);
	}
	if(mithila){
		if(cloth_type>4.5){
			// Hand-dyed yarn grows pale on the outside of a fold and
			// deepens where the silk turns underneath the waistband.
			float roll=smoothstep(.65,.98,VERTEX.y)*(1.-smoothstep(.98,1.107,VERTEX.y));
			float bleach=years*(1.-roll)*smoothstep(-.61,.83,n.y);
			base=mix(base,vec3(.608,.497,.36),.126*bleach);
			base*=1.-.143*roll-.088*(1.-key);
		}else if(cloth_type<1.5){
			float neck=smoothstep(1.31,1.43,VERTEX.y)*(1.-smoothstep(1.474,1.553,VERTEX.y));
			base*=1.-neck*.196;
			base*=mix(vec3(.897,.854,.829),vec3(1.067,1.058,1.034),fract(seed*6.134));
		}else if(cloth_type<2.5){
			float grey=smoothstep(.61,.97,years)*smoothstep(1.455,1.64,VERTEX.y);
			base=mix(base,vec3(.416,.394,.375),grey*.696);
		}else if(cloth_type==3. && rest.y>1.55){
			if(trade==1 || trade==2){
				// Dye the wound layers separately from the final piping.
				bool stripe=(base.g>base.r*.63)==(trade==1);
				float relief=base.r/(trade==1?.746:.834);
				vec3 wrap=mix(companion,dye,.27);
				vec3 piping=mix(vec3(.87,.67,.432),vec3(.4,.115,.068),step(.66,family.y));
				base=relief*(stripe?piping:wrap);
			}else if(trade==0 || trade==3 || trade==6){
				// Keep jasmine pale. Alternate the smaller knots of flowers.
				if(base.g<base.r*.52)base=mix(base,vec3(.94,.543,.107),step(.54,family.y));
			}
		}
	}
	if((mithila || trade==0 || trade==3 || trade==6) && cloth_type<1.5) {
		// Return a little sky to the face and the underside of the jaw.
		// On the coarse mesh each corner can light most of one eyelid.
		float face=smoothstep(1.28,1.53,VERTEX.y);
		vec3 fill=mix(vec3(1.054,1.026,1.009),vec3(.913,.806,.769),twilight);
		light=mix(light,fill,.42*face);
		if(mithila)light+=vec3(.081,.064,.052)*face*(1.-key)*(1.-twilight);
		base*=1.+.092*face;
	}
	paint=base*light*(.62+.38*smoothstep(.0,.49,VERTEX.y));
	vec3 half_angle=normalize(v+mix(sun,fire,twilight));
	float shine=max(.0,dot(n,half_angle));
	float metal=step(3.5,cloth_type)*(1.-step(4.5,cloth_type));
	float rim=pow(1.-facing,3.);
	vec3 amber=mix(vec3(1.,.875,.724),vec3(1.,.695,.32),twilight);
	reflection=amber*(pow(shine,19.)*(.057+.29*metal)+rim*(.072+.126*metal)*key);
	reflection+=amber*metal*pow(shine,73.)*.36;
	if(mithila){
		// Separate compact highlights on a bracelet from the wider
		// response of skin, hair and the cotton below it.
		float woven=smoothstep(4.5,5.,cloth_type);
		reflection*=1.-.42*woven-.28*metal;
		reflection+=vec3(.054,.063,.074)*rim*(1.-twilight)*key*(1.-woven);
	}
	float haze=smoothstep(9.,38.,length(p-CAMERA_POSITION_WORLD))*.205;
	reflection=mix(reflection,vec3(.79,.73,.61),haze);
	paint*=1.-haze;
	// Collapse only after all position changes, including animated feet.
	if(blocked)VERTEX=vec3(.0);
}

void fragment(){
	vec3 c=paint;
	if(cloth_type==1.){
		vec3 colour=texture(portrait,UV).rgb;
		vec3 neck=vec3(collar.g,collar.b,collar.b*.654);
		if(trade==0 || trade==3 || trade==6){
			// The close and far visitors use one UV chart. Keep the
			// forehead mark and the eyelids on their animated vertices.
			vec2 q=vec2(abs(UV.x-.5),UV.y);
			vec2 lips=vec2(q.x,q.y-.404)*vec2(19.,49.);
			vec2 lid=(q-vec2(.066,.309))/vec2(.044,.019);
			vec2 cheek=(q-vec2(.074,.344))/vec2(.057,.042);
			float soften=exp(-dot(lid,lid))*.47+exp(-dot(cheek,cheek))*.22;
			colour=mix(colour,neck*vec3(1.108,1.005,.986),soften);
			colour*=1.+vec3(.087,-.147,-.169)*(1.-smoothstep(.42,1.13,length(lips)));
			vec2 size=vec2(.0057,.0063);
			if(mithila)size*=vec2(.79+.38*family.y,.82+.63*family.y);
			vec2 mark=(q-vec2(.0,.2308))/size;
			float edge=clamp(fwidth(mark.y),.17,1.4);
			float dot_radius=length(mark);
			colour=mix(colour,vec3(.531,.041,.028),1.-smoothstep(1.-edge,1.+edge,dot_radius));
			vec2 iris=(UV-vec2(.26355,.9324))/vec2(.05628,.0571);
			float scale=clamp(length(fwidth(iris)),.084,1.32);
			float glint=1.-smoothstep(.035,.063+.39*scale,length(iris-vec2(.061,-.087)));
			if(!mithila)colour+=vec3(.67,.58,.43)*glint*(1.-smoothstep(.32,1.18,scale));
		}
		if(mithila){
			vec2 chart=vec2(abs(UV.x-.5),UV.y);
			vec2 socket=(chart-vec2(.063,.314))/vec2(.044,.023);
			vec2 cheek=(chart-vec2(.085,.361))/vec2(.061,.054);
			float blush=exp(-dot(cheek,cheek));
			float lid=exp(-dot(socket,socket));
			colour*=1.+vec3(.086,-.017,-.006)*blush-vec3(.094,.077,.048)*lid;
			// The silver follows the dark roots in each guest's own chart.
			// Keep the eyelids, lip pigment and earrings outside the mask.
			float temple=smoothstep(.154,.221,chart.x)*(1.-smoothstep(.382,.421,chart.y));
			float whiskers=smoothstep(.385,.457,chart.y)*(1.-smoothstep(.494,.536,chart.y));
			if(trade==0 || trade==3 || trade==6)whiskers=.0;
			float hair=max(temple,whiskers)*(1.-smoothstep(.11,.28,colour.r));
			float silver=smoothstep(.6,.96,family.x);
			colour=mix(colour,colour*.47+vec3(.364,.313,.283),hair*silver*.77);
			if(trade==1 || trade==2 || trade==4 || trade==5){
				float mark=1.-smoothstep(.004,.009,abs(UV.x-.503));
				mark*=smoothstep(.141,.162,UV.y)*(1.-smoothstep(.216,.234,UV.y));
				vec3 clay=mix(vec3(.594,.178,.086),vec3(.92,.725,.456),step(.43,family.y));
				colour=mix(colour,clay,.71*mark);
			}
			vec2 eye=(UV-vec2(.26355,.9324))/vec2(.05628,.05710);
			// A whole iris can be smaller than a pixel behind the couple.
			// Keep the socket dark when the catchlight is unresolved.
			float radius=length(eye);
			float limit=1.-smoothstep(.23,.59,length(fwidth(eye)));
			float glint=1.-smoothstep(.042,.141,length(eye-vec2(.086,-.083)));
			float lens=1.-smoothstep(.81,1.,radius);
			float iris=1.-smoothstep(.224,.426,radius);
			colour*=1.-lens*(.16+.32*solemn)-.183*iris;
			colour+=vec3(.437,.386,.327)*glint*limit*(1.-.76*solemn);
		}
		c*=mix(neck,colour,collar.r);
	}
	if(cloth_type>=5.){
		vec2 loop=UV*vec2(270.,154.);
		vec2 fade=1.-smoothstep(vec2(.26),vec2(.58),fwidth(loop));
		vec2 stitches=cos(loop*6.283185)*fade;
		c*=1.+dot(stitches,vec2(.064,.042));
		if(mithila && (cloth_type==7. || cloth_type==5.)){
			// Some cloth is plain. Other dye lots carry small spaced flowers
			// or a quiet cross-stripe, filtered down to the thread colour.
			vec2 weave=UV*vec2(13.,9.);
			vec2 cell=abs(fract(weave)-.5);
			float width=clamp(length(fwidth(weave)),.016,.63);
			float clear=1.-smoothstep(.19,.49,width);
			float centre=cell.x+cell.y;
			float bud=1.-smoothstep(.089-width,.113+width,centre);
			vec2 bands=1.-smoothstep(vec2(.031-width),vec2(.053+width),cell);
			float checks=.41*max(bands.x,bands.y)+.46*bands.x*bands.y;
			float pattern=family.y<.35?.0:(family.y<.72?bud:checks);
			c=mix(c,vec3(.79,.579,.299)*(.46+.68*c.r),.51*pattern*clear);
		}
		if(cloth_type==7. && (trade==0 || trade==3 || trade==6)){
			float edge=(UV.x-.5)*(trade==3?1.:-1.);
			float span=trade==6?.020:.028;
			float turn=(trade==0?.028:.055)+(trade==3?.073:.127)*(1.-UV.y)*(1.-UV.y);
			float u=abs(edge-turn);
			float aa=clamp(.62*fwidth(edge),.001,.041);
			float inside=smoothstep(.018,.05,UV.y)*(1.-smoothstep(.84,.939,UV.y));
			float overlap=1.-smoothstep(span-aa,span+aa,u);
			float trim=1.-smoothstep(.001,.002+aa,abs(u-span*.61));
			vec3 border=mix(c*vec3(.61,.55,.68),vec3(.93,.73,.418),trim);
			c=mix(c,border,inside*overlap);
			float rows=trade==6?2.:3.;
			float hem=UV.y*(trade==6?9.:12.);
			float stripe=abs(fract(hem*rows)-.5);
			float room=clamp(fwidth(hem)*rows*.53,.006,.32);
			float gilt=1.-smoothstep(.13-room,.13+room,stripe);
			vec3 warp_colour=trade==0?vec3(.382,.123,.144):(trade==3?vec3(.046,.205,.271):vec3(.461,.079,.145));
			vec3 woven=mix(c,warp_colour,.74);
			c=mix(c,mix(woven,vec3(.973,.715,.309),gilt*.87),1.-smoothstep(.89,1.,hem));
		}
		if(cloth_type!=6.){
			// Block-printed lozenges between a pair of gilt threads. Reduce
			// to a single quiet band when the design spans less than a pixel.
			float scale=cloth_type==7.?3.8:1.;
			float edge=min(UV.y,1.-UV.y)*scale;
			float aa=clamp(fwidth(edge)*.66,.002,.146);
			float band=1.-smoothstep(.115-aa,.115+aa,edge);
			float hem=1.-smoothstep(.012,.012+aa,abs(edge-.117));
			float wire=1.-smoothstep(.008,.008+aa,abs(edge-.025));
			vec2 point=UV*vec2(32.,5.6*scale);
			point.x+=floor(point.y)*.5;
			vec2 cell=abs(fract(point)-.5);
			float width=length(fwidth(point));
			float readable=1.-smoothstep(.16,.55,width);
			float leaf=1.-smoothstep(.068,.094+min(width*.414,.21),abs(cell.x+cell.y-.216));
			float press=clamp(.37*band+max(hem,wire)+leaf*readable*(.286+.37*band),0.,1.);
			c=mix(c,(.36+dot(c,vec3(.33,.38,.27))*.74)*vec3(1.,.77,.382),press);
		}
	}
	ALBEDO=c+reflection;
}
