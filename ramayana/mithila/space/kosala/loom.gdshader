shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled;

// All fitted additions use longitudinal coordinates, including the
// windings at the crown. Follow the curve of the hair and the grain of
// the metal rather than drawing a line across an entire head or tunic.
uniform sampler2D fibres : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D rind : source_color,repeat_enable,filter_linear_mipmap;
uniform vec3 dye=vec3(1.);
uniform float dusk=.0;
uniform bool remove_layer=false;
uniform bool shoulder_veil=false;
uniform bool embossed=false;
uniform sampler2D hammering : repeat_enable,filter_linear_mipmap;

varying vec3 surface;
varying vec3 sight;
varying vec3 n_world;
varying vec3 point;
varying vec3 direction_world;
varying vec3 tint;
varying flat float label;
// The queen's folded border is fixed at the hairline. The portion
// hanging below her nape follows gravity when she bends for the blessing.
vec3 settle(vec3 p,vec3 axis,float inverse_arc){
	vec3 turn=cross(axis,p);
	return p+turn+cross(axis,turn)*inverse_arc;
}

void vertex(){
	if(remove_layer)VERTEX=vec3(.0);
	surface=VERTEX;
	if(shoulder_veil){
		vec3 down=-normalize(vec3(normalize(MODEL_MATRIX[0].xyz).y,normalize(MODEL_MATRIX[1].xyz).y,normalize(MODEL_MATRIX[2].xyz).y));
		vec3 axis=cross(vec3(0.,-1.,0.),down);
		float arc=1./max(.5,1.-down.y);
		float fall=.953*(1.-smoothstep(-.158,.087,VERTEX.y));
		vec3 nape=vec3(.0,.004,-.037);
		VERTEX=mix(VERTEX,nape+settle(VERTEX-nape,axis,arc),fall);
		NORMAL=normalize(mix(NORMAL,settle(NORMAL,axis,arc),fall));
	}
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n_world=MODEL_NORMAL_MATRIX*NORMAL;
	direction_world=MODEL_NORMAL_MATRIX*BINORMAL;
	sight=CAMERA_POSITION_WORLD-point;
	tint=OUTPUT_IS_SRGB?pow(max(COLOR.rgb,vec3(.0)),vec3(.4545)):COLOR.rgb;
	label=floor(UV.x+.004);
}

float thread(float phase){
	return sin(phase)*(1.-smoothstep(.46,3.37,fwidth(phase)));
}

void fragment(){
	vec3 n=normalize(n_world);
	vec3 v=normalize(sight);
	if(dot(n,v)<.0)n=-n;
	vec3 raised=vec3(.5);
	if(embossed && (label==4.||label==5.||label==8.)){
		// The relief stays in the fitted piece's own coordinates. The
		// dents turn with the wearer, the daylight turns across them.
		vec2 local=vec2(surface.x+surface.z*.537,surface.y-.681*surface.z);
		raised=texture(hammering,local*vec2(3.871,3.33)).rgb;
		vec3 axis=direction_world-n*dot(direction_world,n);
		axis*=inversesqrt(max(1.e-6,dot(axis,axis)));
		vec3 bend=axis*(raised.r-.5)+cross(axis,n)*(raised.g-.5);
		n=normalize(n+bend*(label==4.?.19:.287));
	}
	vec3 l=normalize(vec3(-.44,.747,.583));
	vec3 h=normalize(l+v);
	vec3 r=reflect(-v,n);
	float key=smoothstep(-.61,.931,dot(n,l));
	float eye=clamp(dot(n,v),.0,1.);
	float rim=pow(1.-eye,3.);
	float shine=clamp(dot(h,n),.0,1.);
	vec3 light=mix(vec3(.416,.393,.415),vec3(1.141,1.073,.961),key);
	vec3 night=mix(vec3(.276,.27,.33),vec3(1.036,.772,.537),key);
	light=mix(light,night,dusk);
	float u=clamp((fract(UV.x)-.04)/.91,.0,1.);
	float t=UV.y;
	vec2 plane=vec2(surface.x+.614*surface.z,surface.y-.417*surface.z);
	vec3 grain=texture(rind,plane*vec2(6.784,3.717)).rgb;
	vec3 seed=texture(fibres,vec2(u*1.69,t*.96)+plane*.31).rgb;
	float lum=dot(grain,vec3(.393,.524,.083));
	vec3 base=tint*dye;
	vec3 colour=base*light;
	if(label==1. || label==7. || label==10. || label==11.){
		// The bright band on a lock runs across the fibres. Vary the
		// alignment a little with the irregular edges of each lock.
		vec3 along=direction_world-n*dot(n,direction_world);
		float size=length(along);
		along/=max(size,1.e-9);
		float direction=abs(dot(along,h));
		bool mass=label==10.;
		bool hairline=label==11.;
		float phase=u*(mass?713.:111.)+.716*sin(8.73*t+u*16.)+.77*grain.g;
		float roots=thread(phase)+.47*thread(phase*1.72+2.12*seed.g)+.73*thread(phase*.49+sin(t*18.));
		float mist=smoothstep(.07,.59,size)*smoothstep(.0,.27,u)*(1.-smoothstep(.71,1.,u));
		if(mass || hairline)mist=smoothstep(.07,.59,size);
		float silk=pow(max(.0,1.-direction*direction),9.)*mist;
		float streak=pow(max(.0,1.-direction*direction),31.)*mist;
		colour=base*(light*.762+.039)*(.94+.128*roots+.278*lum);
		vec3 sheen=label==7.?vec3(.202,.142,.113):vec3(.168,.151,.137);
		if(mass || hairline){
			float highlights=thread(phase*.181+.832*sin(t*8.42))* (mass?1.:.0);
			colour*=1.+.107*highlights;
			sheen*=1.49+.17*highlights;
		}
		colour+=sheen*(.356*pow(shine,21.)+.26*rim+.219*silk*(.13+key)+.124*streak*key)*(.831+.124*roots+.171*seed.r);
	}else if(label==2. || label==3. || label==9.){
		float warp=thread(609.*u+.791*sin(t*38.));
		float weft=thread(423.*t+.58*sin(u*13.));
		float edge=min(u,1.-u);
		float footprint=clamp(.49*fwidth(u),.001,.041);
		float binding=1.-smoothstep(.034-footprint,.034+footprint,edge);
		float fine=1.-smoothstep(.006-footprint,.006+footprint,abs(edge-.067));
		float panel=1.-smoothstep(.132-footprint,.133+footprint,edge);
		float petal=abs(fract(7.25*t)-.5);
		float diamond=abs(2.31*petal+.95*abs((edge-.099)*29.)-.588);
		float aa=clamp(.47*fwidth(diamond),.018,.34);
		float seedline=1.-smoothstep(.111-aa,.111+aa,diamond);
		bool silk=label==3.;
		float brocade=max(binding,max(fine,(silk?seedline:.17)*panel));
		vec3 selvedge=silk?vec3(.874,.584,.275):mix(vec3(.694,.484,.331),base,.66);
		float sheen=pow(shine,silk?22.:9.)*(silk?.199:.047)+.119*rim;
		float spun=.756+.417*seed.r+.142*lum+.029*warp+.027*weft;
		vec3 bounce=mix(light,vec3(.756,.673,.58),.22);
		colour=bounce*mix(base,selvedge,brocade)*spun;
		colour+=vec3(1.,.821,.62)*sheen*(.61+.213*seed.g+.74*brocade);
	}else if(label==5. || label==8.){
		float bevel=smoothstep(.07,.943,abs(r.y));
		float gate=smoothstep(.25,.95,dot(r,normalize(vec3(-.59,.49,.627))));
		float edge=pow(max(.0,1.-abs(dot(r,normalize(vec3(.711,-.036,.697))))),9.);
		float oxide=embossed?raised.b:.32+.58*lum;
		float polish=smoothstep(.33,.55,oxide);
		float gloss=mix(24.,79.,polish);
		float glow=.062+.59*pow(shine,gloss)+.184*gate+.162*edge+.13*rim;
		vec3 reflected=label==5.?vec3(1.,.799,.461):vec3(.796,.843,.881);
		// Burnishing at the rim, a cool patina in the low areas.
		float edge_dist=min(u,1.-u);
		float aa=clamp(.51*fwidth(u),.002,.069);
		float turned=1.-smoothstep(.042-aa,.042+aa,edge_dist);
		float chips=smoothstep(.27,.715,oxide);
		float patina=(1.-smoothstep(.194,.421,oxide))*(1.-turned);
		vec3 alloy=mix(base,base*vec3(.599,.782,.868),patina*.64);
		alloy*=.698+.315*oxide+.115*bevel+.091*turned;
		colour=alloy*light+reflected*glow*(.423+.672*chips+.262*turned);
		colour+=vec3(.079,.103,.119)*smoothstep(.0,.68,r.y)*(.21+polish);
	}else if(label==6.){
		float rings=thread(179.*t+4.*sin(u*9.424)+7.62*lum);
		colour*=.784+.511*lum+.073*rings;
		colour+=vec3(.181,.152,.121)*(.83*pow(shine,26.)+.37*rim);
	}else{
		// Oiled hide, compressed along a double-stitched border.
		float oxide=embossed?raised.b:.32+.58*lum;
		float wear=smoothstep(.353,.72,oxide);
		float edge=min(u,1.-u);
		float aa=clamp(fwidth(u),.002,.071);
		float seam=1.-smoothstep(.011-aa,.011+aa,abs(edge-.069));
		float line=1.-smoothstep(.006-aa,.006+aa,abs(edge-.038));
		float holes=smoothstep(.03,.419,thread(115.*t));
		float relief=seam*(.326*holes-.18)+.133*line;
		colour*=.673+.47*oxide+relief+.099*pow(shine,3.);
		colour+=vec3(.148,.113,.072)*(wear*.496+pow(shine,29.)*.761+rim*.41);
	}
	vec3 excess=max(colour-vec3(.79),vec3(.0));
	ALBEDO=colour-excess+excess/(1.+2.63*excess);
}
