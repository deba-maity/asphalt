shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D hide : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;
uniform float dusk = 0.;
uniform bool grey = false;
uniform int part = 0; // trunk, head, upper limb, cannon, tail, ear, sole
uniform float stocking = 0.;
uniform vec3 origin = vec3(0.);
uniform mat4 shoulder;
uniform vec4 swing = vec4(0.,0.,0.,1.);
uniform float flex = 0.;
uniform vec3 movement = vec3(0.); // clock, gait energy, feeding
uniform float blink = 0.;
varying vec3 local;
varying vec3 norm;
varying vec3 eye;
varying flat float finish;

vec3 turn(vec3 p, vec4 q) {
	return p + 2.*cross(q.xyz,cross(q.xyz,p)+q.w*p);
}

void vertex() {
	finish=floor(COLOR.a*8.+.5);
	local=VERTEX;
	vec3 p=VERTEX;
	vec3 n=NORMAL;
	float time=movement.x;
	float pace=movement.y;
	if (part==0) {
		// Distribute each turn from withers to poll. At the crest the
		// blend reaches the same rigid pose as the skull and the bit.
		vec3 base=vec3(0.,1.31,.65);
		vec3 hinge=vec3(0.,2.037,1.343);
		float neck=smoothstep(2.141,3.022,p.y+p.z);
		float nod=flex*.5*smoothstep(3.072,3.382,p.y+p.z);
		vec4 q=normalize(mix(vec4(0.,0.,0.,1.),swing,neck));
		vec4 tilt=vec4(sin(nod),0.,0.,cos(nod));
		if(finish==7.){
			float free=smoothstep(.038,.202,abs(p.x));
			p.z-=free*pace*(.032+.022*sin(7.14*time+p.z*11.));
			p.x+=free*(.007+.014*pace)*sin(5.31*time+p.z*16.);
		}
		p.x*=1.+.012*(1.-smoothstep(.074,.51,abs(p.z)))*sin(time*2.16);
		p=turn(turn(p-hinge,tilt)+hinge-base,q)+base;
		n=turn(turn(n,tilt),q);
	}else if(part==1){
		if(finish==5.){
			p.y=mix(p.y,.698+.137*(p.z-.932),.974*blink);
			p.x*=1.-.045*blink;
		}
		vec2 r=p.yz-vec2(.742,.785);
		float jaw=smoothstep(.465,.56,dot(r,vec2(-.655,.756)));
		jaw*=1.-smoothstep(-.06,-.021,dot(r,vec2(.756,.655)));
		p.y-=jaw*movement.z*(.007+.006*sin(time*8.78));
	}else if(part==2){
		// Keep the bulk of the shoulder and hip on the body as each
		// knee leads its stride. The lower attachment follows the foot IK.
		float weight=smoothstep(-.185,.21,p.y);
		p=mix(p,(shoulder*vec4(p,1.)).xyz,weight);
		n=mix(n,mat3(shoulder)*n,weight);
	}else if(part==4){
		float loose=smoothstep(.045,1.08,-p.y);
		p.x+=loose*(.033+.065*pace)*sin(4.06*time+5.06*p.y+11.*p.x);
		p.z+=loose*.04*sin(3.56*time+4.*p.y);
	}
	VERTEX=p;
	NORMAL=normalize(n);
	norm=MODEL_NORMAL_MATRIX*NORMAL;
	eye=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(p,1.)).xyz;
}

// Rest-space mottling follows the animal when joints flex. Interpolate
// adjacent cells in three dimensions so the coat wraps over the barrel.
vec4 flecks(vec4 seed) {
	vec4 p=fract(seed);
	p*=p+37.39;
	return fract(2.*p*p);
}

float nap(vec3 p) {
	vec3 r=fract(p);
	r=r*r*(3.-2.*r);
	vec4 seed=dot(floor(p),vec3(.10293,.14671,.28391))+vec4(0.,.10293,.14671,.24964);
	vec4 h=mix(flecks(seed),flecks(seed+.28391),r.z);
	return mix(mix(h.x,h.y,r.x),mix(h.z,h.w,r.x),r.y);
}

void fragment() {
	vec3 n=normalize(norm);
	vec3 v=normalize(eye);
	vec3 sun=normalize(vec3(-.36,.73,.56));
	vec3 half_vec=normalize(v+sun);
	float light=smoothstep(-.52,.84,dot(sun,n));
	float graze=1.-clamp(abs(dot(v,n)),0.,1.);
	float shine=max(0.,dot(n,half_vec));
	float ao=1.;
	float gloss=.043;
	float sharpness=24.;
	float sheen=.066;
	vec3 c=COLOR.rgb;
	vec2 uv=vec2(local.z+.61*local.x, local.y+.37*local.x+.134*local.z);
	float grain_fine=texture(hide,uv*vec2(2.21,5.91)).r;
	float grain_long=texture(grain,uv.yx*vec2(2.7,.65)).g;
	if(finish==4.){
		vec3 location=local+origin;
		float shade=nap(location*7.71);
		float tuft=nap(location*17.37+.557);
		if(grey){
			float weight=smoothstep(.254,.679,c.r);
			float dapple=smoothstep(.21,.76,shade*.68+tuft*.32);
			vec3 pale=vec3(.731,.704,.683)*(.884+.154*dapple+.073*tuft);
			c=mix(vec3(.164,.153,.151),pale,weight);
		}else{
			c*=.933+.089*shade+.049*tuft;
		}
		if(part==1){
			// Both markings follow the bridge of the nose in rest space.
			vec3 r=local-vec3(0.,.742,.785);
			float u=dot(r.yz,vec2(-.655,.756));
			float top=dot(r.yz,vec2(.756,.655));
			float x=r.x+.005*sin(26.*u)+.003*cos(67.*u);
			float width=.019+.027*(1.-smoothstep(.017,.086,abs(u-.168)));
			float edge=abs(x)-width+.011*(grain_fine-.47)+.013*(tuft-.5);
			float blaze=(1.-smoothstep(-.004,.004,edge))*smoothstep(.069,.083,top);
			blaze*=smoothstep(.041,.13,u)*(1.-smoothstep(.48,.534,u));
			c=mix(c,vec3(.92,.844,.709),blaze*(grey?.14:1.));
		}
		if(part==3){
			float line=local.y+stocking+.014*sin(local.x*117.+local.z*36.);
			c=mix(c,vec3(.831,.751,.607),1.-smoothstep(-.009,.009,line));
			ao=.778+.222*smoothstep(-.408,-.13,local.y);
		}
		if(part==0)ao=.69+.31*smoothstep(.812,1.27,local.y);
		if(part==2)ao=.723+.277*smoothstep(.791,1.27,location.y);
		c*=.874+.227*grain_fine+.034*grain_long;
		gloss=.116;
		sharpness=32.;
		sheen=.149;
	}else if(finish==7.){
		vec2 strands=vec2(local.z*9.+local.x*4.1,local.y*1.85);
		if(part==4)strands.x=local.x*13.+local.z*4.;
		if(grey)c*=vec3(1.41,1.81,2.03);
		float strand=local.x*1327.+local.z*924.+4.*sin(local.y*81.+local.x*111.);
		float fibre=cos(strand)*(1.-smoothstep(1.3,3.6,fwidth(strand)));
		c*=.641+.963*texture(grain,strands).r+.204*fibre;
		gloss=.072;
		sheen=.162;
	}else if(finish==5.){
		sharpness=91.;
		gloss=.592;
		sheen=.063;
		float spot=length(vec2((local.y-.707)*211.,(local.z-.949)*186.));
		c+=vec3(.774,.836,.863)*(1.-smoothstep(.11,1.327,spot))*(1.-blink);
	}else if(finish==2.){
		c*=.79+.4*grain_long;
		gloss=.68;
		sharpness=56.;
		sheen=.245;
	}else if(finish==6.){
		c*=.79+.284*grain_fine;
		ao=part==6?.72:1.;
	}else{
		c*=.791+.417*grain_fine;
		if(finish==1.&&part==0&&local.z>.148){
			float dist=abs(local.y-(1.183-.078*local.z));
			float along=(abs(local.x)-local.z)*21.;
			float edge=(1.-smoothstep(.002,.006,abs(dist-.054)))*smoothstep(.061,.426,c.r);
			c=mix(c,vec3(.927,.593,.288),edge*(.52+.21*cos(along*6.283)));
		}
		gloss=.144;
		sharpness=39.;
	}
	vec3 day=mix(vec3(.493,.451,.448),vec3(1.265,1.196,1.096),light)+.107*max(0.,n.y);
	vec3 late=vec3(.383,.39,.514)+vec3(.684,.47,.263)*light;
	vec3 spec=mix(vec3(1.,.907,.774),vec3(1.,.733,.453),dusk);
	if(finish==2.)spec*=vec3(1.,.84,.566);
	float highlight=gloss*pow(shine,sharpness)+sheen*light*graze*graze;
	ALBEDO=ao*(c*mix(day,late,dusk)+spec*highlight*(1.-.452*dusk));
}
