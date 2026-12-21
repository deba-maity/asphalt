shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform float seconds=0.;
uniform int detail=1;
varying vec4 dye;
varying flat float kind;
varying flat float sign_x;
varying flat float seed;

float hash(float q) {
	return fract(sin(q*13.7369)*138.93);
}

void vertex(){
	float i=VERTEX.z;
	kind=i;
	float age=max(.0,seconds-INSTANCE_CUSTOM.x);
	float speed=INSTANCE_CUSTOM.y;
	float soil=INSTANCE_CUSTOM.z;
	sign_x=2.*INSTANCE_CUSTOM.w-1.;
	seed=39.64*float(INSTANCE_ID)+i*12.404;
	float u=hash(seed+4.53);
	float v=hash(seed*1.873);
	float b=hash(seed+16.47);
	vec3 point=MODEL_MATRIX[3].xyz;
	vec3 pos=point;
	dye=vec4(.0);
	if(i<.5){
		// The damp mark outlasts the displaced litter.
		if(soil>.5&&age<7.4){
			pos+=mat3(MODEL_MATRIX)*vec3(UV.x*.087,.0,UV.y*.149);
			dye=vec4(.139,.077,.032,(.39+.17*speed)*(1.-smoothstep(2.9,7.4,age)));
		}
	}else if(i<3.5){
		if(detail>0&&age<.98){
			float f=min(1.,age*(1.34+.26*v));
			float span=(.054+.213*sqrt(f))*(.68+.69*speed);
			float drift=.23*speed*(.71+b);
			vec3 mist=vec3((u-.5)*(.092+.49*age),.039+age*(.084+.125*v),-.018-drift*age);
			pos+=mat3(MODEL_MATRIX)*mist;
			pos+=mat3(INV_VIEW_MATRIX)*vec3(UV*vec2(span,span*.65),.0);
			float amount=(.063+.23*soil)*(.14+.86*speed)*sin(f*3.14159);
			dye=vec4(.856,.647,.406,amount);
		}
	}else if(detail>0&&age<2.45&&(detail>1||i<8.)){
		// A small piece of ochre leaf or blossom. Use a ballistic arc
		// until ground contact, then drag and gravity damp its tumble.
		float life=1.23+1.19*u;
		float jump=(.33+1.411*v)*(.59+speed*.61);
		float airtime=2.*jump/7.83;
		float t=min(age,airtime);
		float lift=t*(jump-3.915*t);
		float rest=max(.0,age-airtime);
		float move=t+.096*(1.-exp(-9.*rest));
		float lateral=sign(u-.5)*(.07+(.165+.85*u)*move);
		float spin=(u-.5)*28.*move+v*6.;
		vec3 origin=vec3(lateral,.012+lift,-.033-move*(.27+b)*(.655+.66*speed));
		float tilt=cos(spin*.81)*1.31*exp(-11.*rest);
		vec2 size=vec2(.009,.019)*(.51+v)*(.49+speed*.587);
		vec2 local_uv=UV*size;
		vec3 flutter=vec3(local_uv.x*cos(tilt),local_uv.x*sin(tilt),local_uv.y);
		flutter.xz=mat2(vec2(cos(spin),sin(spin)),vec2(-sin(spin),cos(spin)))*flutter.xz;
		pos+=mat3(MODEL_MATRIX)*(origin+flutter);
		vec3 earth=mix(vec3(.317,.195,.049),vec3(.708,.543,.146),b);
		vec3 blossom=mix(vec3(.952,.458,.048),vec3(.982,.634,.532),b);
		float a=(1.-smoothstep(life-.66,life,age))*smoothstep(.014,.082,age);
		dye=vec4(mix(blossom,earth,soil)*(.76+.29*cos(tilt)),a*(.49+.46*speed));
	}
	VERTEX=transpose(mat3(MODEL_MATRIX))*(pos-point);
}

float imprint(vec2 uv,vec2 centre,vec2 width){
	vec2 d=(uv-centre)/width;
	return 1.-smoothstep(.59,1.,dot(d,d));
}

void fragment(){
	float a=dye.a;
	vec2 p=UV*vec2(sign_x,1.);
	if(kind<.5){
		float heel=imprint(p,vec2(-.018,-.54),vec2(.453,.37));
		float arch=imprint(p,vec2(.208,-.152),vec2(.254,.458));
		float ball=imprint(p,vec2(.0,.323),vec2(.625,.358));
		float toes=imprint(p,vec2(-.337,.706),vec2(.158,.136));
		toes+=imprint(p,vec2(-.064,.748),vec2(.12,.103));
		toes+=imprint(p,vec2(.159,.726),vec2(.087,.081));
		toes+=imprint(p,vec2(.334,.666),vec2(.078,.073));
		toes+=imprint(p,vec2(.482,.581),vec2(.067,.056));
		a*=max(max(heel,.712*arch),max(ball,toes));
		a*=.76+.24*fract(31.*sin(p.y*49.+p.x*17.124));
	}else if(kind<3.5){
		float r=dot(p,p);
		a*=exp(-2.8*r)*(1.-smoothstep(.54,1.,r))*(.844+.156*sin(6.4*p.y+cos(p.x*9.32+seed)));
	}else{
		a*=1.-smoothstep(.52,.98,dot(p,p));
	}
	ALBEDO=dye.rgb;
	ALPHA=a;
}
