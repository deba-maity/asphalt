shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// Fitted finery uses the same material codes as the original workshop.
// Light is evaluated per pixel across the small curved gems and wires.
uniform sampler2D silk:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D grain:source_color,repeat_enable,filter_linear_mipmap;
uniform float dusk=0.;
uniform float finish=0.;
uniform bool veil=false;
uniform vec3 wool=vec3(1.);
varying vec3 surface;
varying vec3 normal_world;
varying vec3 eye_world;
varying flat float kind;

void vertex(){
	surface=VERTEX;
	vec3 fibre_normal=NORMAL;
	if(veil){
		// The crown settles against the hair. Below the ears the silk
		// hangs towards the shoulders even with the head bowed.
		vec3 up=normalize(vec3(MODEL_MATRIX[0].y,MODEL_MATRIX[1].y,MODEL_MATRIX[2].y));
		vec3 turn=cross(vec3(.0,1.,.0),up);
		float weight=.937*smoothstep(.0,.166,.076-VERTEX.y)*smoothstep(.015,.419,-up.z);
		float factor=1./max(.25,1.+up.y);
		vec3 fall=cross(turn,VERTEX-vec3(.0,.073,-.052));
		VERTEX+=weight*(fall+cross(turn,fall)*factor);
		vec3 slope=cross(turn,NORMAL);
		fibre_normal+=weight*(slope+cross(turn,slope)*factor);
	}
	normal_world=MODEL_NORMAL_MATRIX*fibre_normal;
	eye_world=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	kind=finish>0.?finish:floor(COLOR.a*8.+.5);
}

void fragment(){
	vec3 n=normalize(normal_world);
	vec3 v=normalize(eye_world);
	if(dot(n,v)<.0)n=-n;
	vec3 l=normalize(vec3(-.39,.76,.59));
	vec3 h=normalize(v+l);
	vec3 r=reflect(-v,n);
	vec3 base=COLOR.rgb;
	float facing=clamp(dot(v,n),.0,1.);
	float edge=pow(1.-facing,3.);
	float key=smoothstep(-.48,.88,dot(n,l));
	float gloss=clamp(dot(n,h),.0,1.);
	float window=smoothstep(.27,.87,dot(r,normalize(vec3(.59,.34,.76))));
	float sweep=pow(max(.0,1.-abs(dot(r,normalize(vec3(.89,-.09,.4))))),13.);
	vec2 plane=vec2(surface.x+.621*surface.z,surface.y-.38*surface.z);
	float grain_a=texture(grain,plane*vec2(13.2,4.3)).r;
	float weft=texture(silk,plane.yx*vec2(4.13,9.)).r;
	vec3 sun=mix(vec3(.419,.392,.428),vec3(1.18,1.1,.961),key);
	vec3 lamp=mix(vec3(.33,.291,.379),vec3(1.18,.879,.623),key);
	vec3 light=mix(sun,lamp,dusk);
	vec3 c=base*light;
	if(kind==2.){
		// Warm hammered bezels, translucent stones and cream seed pearls.
		float ruby=smoothstep(.09,.24,base.b-base.g)*smoothstep(.31,.73,base.r);
		float green=smoothstep(.052,.29,base.g-base.r);
		float gem=max(ruby,green);
		float pearl=smoothstep(.52,.72,base.b)*smoothstep(.65,.85,base.r);
		float reflection=.147*window+.24*sweep+.61*pow(gloss,62.)+.17*edge;
		vec3 metal=base*light*(.67+.22*grain_a+.14*key);
		metal+=vec3(1.,.778,.442)*(.051+.129*key+.42*reflection);
		metal*=mix(.72,1.,smoothstep(-.654,.37,r.y));
		vec3 cabochon=base*light*(.37+.93*pow(facing,4.)+.27*edge);
		cabochon+=base*.37*smoothstep(.08,.77,-r.y);
		cabochon+=vec3(.94,.902,.84)*(.57*pow(gloss,93.)+.22*sweep+.17*edge);
		vec3 nacre=base*light*.84+vec3(.24,.217,.173)*(pow(gloss,13.)+.56*edge);
		c=mix(mix(metal,cabochon,gem),nacre,pearl);
	}else if(kind==3.||kind==4.){
		float a=atan(surface.x,surface.z+.005);
		float phase=457.*surface.y+5.31*sin(2.31*a+surface.y*44.);
		float filter_size=1.-smoothstep(.53,3.27,fwidth(phase));
		float rib=(veil?.029:.058)*filter_size*sin(phase+3.6*weft+.52*grain_a);
		float sheen=pow(gloss,8.)*.113+.19*edge;
		c=base*wool*light*(.715+.51*weft+.19*grain_a+rib);
		c+=vec3(.652,.548,.477)*sheen;
	}else if(kind==7.){
		float a=atan(surface.x,surface.z+.038);
		float lock=a*173.+surface.y*611.+sin(a*5.+surface.y*87.);
		float comb=cos(lock)*(1.-smoothstep(.42,3.4,fwidth(lock)));
		float lay=surface.y*951.+surface.z*342.+sin(a*13.)*2.43;
		float strand=sin(lay+grain_a*5.76)*(1.-smoothstep(.77,3.2,fwidth(lay)));
		float lustre=pow(gloss,13.)*(.86+.21*comb+.14*strand);
		c*=.77+.52*grain_a+.144*comb+.164*strand;
		c+=vec3(.182,.139,.108)*(lustre+.31*edge+.08*strand);
	}else{
		c*=.796+.66*grain_a;
		c+=vec3(.101,.068,.043)*pow(gloss,21.);
	}
	vec3 bright=max(c-vec3(.77),vec3(.0));
	ALBEDO=c-bright+bright/(1.+2.52*bright);
}
