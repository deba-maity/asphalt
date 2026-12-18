shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

#include "res://mithila/space/promise/guest_motion.gdshaderinc"

uniform sampler2D portrait : source_color, filter_linear_mipmap, repeat_disable;
uniform float house_clock = 0.0;
uniform float solemn = 0.0;
uniform bool directed = false;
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
	float turn=wave*(.111*high-.064*carry);
	vec3 d=vec3(across*carry-turn*v.z,.017*(1.-beat)*carry,turn*v.x);
	// Keep the stance narrower in motion, letting the fabric swing
	// across the two legs rather than splitting down the middle.
	d.x-=leg*v.x*.277;
	d.z+=leg*foot.x+leg*(1.-ankle)*.079*foot.z;
	d.y+=leg*foot.y+ankle*(v.z+.016)*(.12*(1.-foot.z)*foot.x-.28*foot.z);
	d.z-=arm*wave*sign(v.x)*.132;
	d.y+=arm*wave*wave*.021;
	v+=weight*d;
	normal.xz+=weight*turn*vec2(-normal.z,normal.x);
	normal.yz+=weight*leg*(.42*foot.x-.23*foot.z)*vec2(normal.z,-normal.y);
}

void vertex() {
	vec2 bits=round(UV/16.);
	UV-=bits*16.;
	bits/=127.;
	vec4 gait=vec4(bits.x,max(bits.y,.0),max(-bits.y,.0),1.-smoothstep(.021,.391,VERTEX.y));
	collar=vec3(CUSTOM0.w,CUSTOM1.w,CUSTOM2.w);
	float seed=INSTANCE_CUSTOM.a;
	float now=local_time(house_clock,seed);
	float moving=INSTANCE_CUSTOM.b;
	float cycle=INSTANCE_CUSTOM.g;
	float wave=cos(6.283185*cycle);
	float strain=anticipation(recollection,seed);
	float t=work_cycle(now,solemn,seed,moving,wave,strain);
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
	float upper=smoothstep(.82,1.42,VERTEX.y);
	VERTEX.y+=upper*(sin(1.724*now)*.0046-.021*shock+.004*settle);
	VERTEX.z+=upper*(-.061*shock+.014*settle)*(1.18-.37*seed);

	// Keep an orbit or reverse angle clear of a nearby spectator.
	vec3 mark=MODEL_MATRIX[3].xyz+vec3(0.,1.3,0.);
	vec3 to_guest=mark-CAMERA_POSITION_WORLD;
	float distance_fwd=dot(to_guest,-INV_VIEW_MATRIX[2].xyz);
	vec3 off_axis=to_guest+INV_VIEW_MATRIX[2].xyz*distance_fwd;
	bool blocked=length(to_guest)<.69;
	if(directed&&distance_fwd<3.24&&distance_fwd>-.2&&length(off_axis)<.80)blocked=true;

	vec3 middle=decode_normal(UV2.x);
	vec3 last=decode_normal(UV2.y);
	vec3 axis=mix(mix(NORMAL,middle,t),mix(middle,last,t),t);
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
		float yaw=.078*sin(.81*now)+glance*.544*dot(toward,MODEL_MATRIX[0].xz);
		float tilt=.069*shock-.065*settle+.023*sin(1.41*now+seed);
		// The reader checks the leaves. Others look at what they hold
		// or at a neighbour, returning briefly to the approaching player.
		float inspect=trade==2?.233:((trade==0||trade==5)?.106:.046);
		tilt+=inspect*(1.-moving)*(1.-glance)*(.3+.7*t)+.09*strain;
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
	vec3 dye=silks[int(clamp(floor(INSTANCE_CUSTOM.r*14.+.5),0.,14.))];
	vec3 base=COLOR.rgb;
	cloth_type=floor(COLOR.a*8.+.5);
	if(cloth_type>4.5) {
		vec3 accent=mix(mix(vec3(.143,.173,.217),dye.brg,.465),dye,.227);
		base*=cloth_type==6.?accent:dye;
		base=base*.905+vec3(.046,.023,.019);
	}else if(cloth_type>3.5){
		base*=mix(vec3(.891,.74,.61),vec3(1.,.971,.914),seed);
	}else if(cloth_type<1.5){
		base*=mix(vec3(.83,.799,.823),vec3(1.071,1.094,1.128),seed);
	}
	paint=base*light*(.62+.38*smoothstep(.0,.49,VERTEX.y));
	vec3 half_angle=normalize(v+mix(sun,fire,twilight));
	float shine=max(.0,dot(n,half_angle));
	float metal=step(3.5,cloth_type)*(1.-step(4.5,cloth_type));
	float rim=pow(1.-facing,3.);
	vec3 amber=mix(vec3(1.,.875,.724),vec3(1.,.695,.32),twilight);
	reflection=amber*(pow(shine,19.)*(.057+.29*metal)+rim*(.072+.126*metal)*key);
	reflection+=amber*metal*pow(shine,73.)*.36;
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
		c*=mix(neck,colour,collar.r);
	}
	if(cloth_type>=5.){
		vec2 loop=UV*vec2(270.,154.);
		vec2 fade=1.-smoothstep(vec2(.26),vec2(.58),fwidth(loop));
		vec2 stitches=cos(loop*6.283185)*fade;
		c*=1.+dot(stitches,vec2(.064,.042));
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
