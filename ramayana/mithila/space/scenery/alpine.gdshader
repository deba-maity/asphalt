shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// Keep all detail in object space, including the veins on the underside
// of the torn summit which the player sees on the way back to the camp.
uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D soil : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D mineral : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D faults : filter_linear_mipmap, repeat_enable;
uniform float dawn=.59;
uniform bool carried=false;
uniform bool winter=false;
uniform bool bloom=false;
uniform bool meadow=false;
varying vec3 normal;
varying vec3 axes;
varying vec3 p;
varying vec3 eye;
varying flat int layer;

#include "res://mithila/space/scenery/meadow_relief.gdshaderinc"

void vertex(){
	layer=int(floor(COLOR.a*(255./16.)));
	p=VERTEX;
	if(meadow){
		// Settle the petal's root onto the same sloping turf at any pulse
		// scale. Keep the actor-controlled fold and withdrawal intact.
		vec2 centre=MODEL_MATRIX[3].xz;
		vec2 sprout=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
		VERTEX.y+=(relief(sprout)-relief(centre))/length(MODEL_MATRIX[1].xyz);
	}
	p.y*=carried?1.:length(MODEL_MATRIX[1].xyz);
	normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	axes=NORMAL*NORMAL;
	eye=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
	vec3 n=normalize(normal);
	vec3 v=normalize(eye);
	n*=dot(n,v)<.0 ? -1. : 1.;
	vec3 light=normalize(vec3(-.619,.533,.557));
	vec3 paint=COLOR.rgb;
	float spark=.0;
	float copper=.0;
	float detail=.0;
	float cold=.0;
	if(layer>=10){
		float limb=abs(dot(light,n));
		float center=1.-smoothstep(.013,.067,abs(UV.x-.5));
		float tip=smoothstep(.67,.971,UV.y);
		float vein=sin(UV.x*31.416+.937*sin(7.316*UV.y));
		if(layer==10){
			float silk=.836+.179*limb+.061*center+.061*vein;
			paint*=silk;
			paint=mix(paint,vec3(1.,.947,.751),tip*.123);
			paint+=vec3(.046,.018,.011)*center;
			spark=.126;
		}else if(layer==11){
			float veinlets=sin(41.671*(UV.y-abs(UV.x-.5)*.617));
			paint*=.846+.147*limb+.227*center+.067*veinlets;
			paint+=vec3(.067,.098,.031)*tip;
			spark=.174;
		}else{
			paint*=1.127;
			spark=.231;
		}
	}else if(layer==3 || layer==8){
		// Thin needles, petals and leaf edges transmit some of the key.
		float fold=.807+.206*abs(dot(light,n));
		paint*=fold;
		if(layer==8)paint+=vec3(.093,.073,.024);
		if(layer==3 && winter){
			float silver=smoothstep(.317,.83,n.y+.163*sin(7.371*p.x-5.971*p.z));
			paint=mix(paint,vec3(.774,.826,.861),silver*.836);
		}
	}else{
		vec3 q=p*(carried?2.73:.479);
		vec2 plane=vec2(q.x*.618-.792*q.z,q.y+.217*q.x+.145*q.z);
		vec3 warp=texture(faults,q.xz*.271+plane*.139).rgb-.5;
		vec2 shift=vec2(.093,.071)*warp.yz;
		float dust=texture(soil,q.xz*.719+plane*.629+shift).g-.436;
		float grit=texture(mineral,q.xz+shift).g*axes.y
			+texture(mineral,q.yz+shift).g*axes.x+texture(mineral,q.xy+shift).g*axes.z-.508;
		float cracks=texture(grain,plane*vec2(.669,.49)+shift+.319*dust).g-.356;
		float breakage=1.-smoothstep(-.27,-.15,cracks-.63*dust+.204*warp.x);
		detail=clamp(1.748*dust+2.738*grit+.744*cracks+.483*warp.y,-.421,.46);
		float cleave=sin(plane.y*13.771+plane.x*.843+warp.x*6.216+7.189*detail);
		if(layer==1){
			paint*=.96+detail*.816-.176*breakage;
		}else if(layer==9){
			float worn=smoothstep(.863,1.571,length(p.xz)+.289*warp.z+.273*dust);
			vec3 firn=mix(vec3(.876,.934,.962),vec3(.551,.787,.871),worn);
			paint=firn*(1.+detail*.369+warp.z*.107);
			cold=.973;
			spark=.361;
		}else if(layer==5){
			float growth=smoothstep(-.169,.174,dust+warp.x+.54*cracks+.074*cleave);
			vec3 moss=vec3(.553,.671,.224);
			paint=mix(paint,moss,growth*.574);
			paint*=.986+.912*detail-.317*breakage;
		}else{
			float cap=smoothstep(.364,.847,min(paint.b,paint.g)-.193*breakage);
			float rise=carried?smoothstep(1.544,2.596,p.y):1.;
			float slope=smoothstep(.243,.987,n.y+.747*detail+.649*warp.b);
			cold=clamp((.717*cap+.718*slope)*rise,.0,1.);
			copper=layer==4?.721:smoothstep(.184,.448,paint.r-paint.b);
			cold*=1.-copper;
			vec3 glacier=mix(vec3(.447,.706,.843),vec3(.937,.973,.991),slope);
			float lightness=.944+detail*(1.127-.537*cold)+.067*cleave-.248*breakage;
			if(layer==2){
				vec2 cleft=q.xz+vec2(.074,-.046)*q.y;
				float fracture=texture(faults,cleft*.914+.07*warp.zy).b-.5;
				float split=1.-smoothstep(.0,.054,abs(fracture+detail*.317));
				float glow=.21+.143*warp.y+.47*split;
				paint=mix(paint,vec3(.37,.861,.893),glow);
				paint+=vec3(.174,.143,.134)*split;
				cold*=.636;
				lightness=.953+.486*detail;
			}
			if(carried){
				vec2 split=q.xz+vec2(-.32,.796)*q.y;
				vec3 regolith=texture(faults,split*.238+.156*warp.xy).rgb-.5;
				float shale=smoothstep(-.244,.269,regolith.g+.723*warp.x+.34*detail);
				float slant=split.x-.714*split.y+.48*q.y;
				float vein=.12+.391*regolith.z+.197*warp.g+.041*slant;
				float shine=1.-smoothstep(.001,.032,abs(vein-.037*detail));
				vec3 coal=mix(vec3(.243,.231,.264),vec3(.469,.415,.359),shale);
				paint=mix(paint,coal,.64-.23*rise);
				paint*=.94+.817*regolith.g+.513*warp.z;
				paint+=vec3(.209,.117,.063)*shine;
				copper*=smoothstep(-.317,.23,detail+.64*regolith.r);
				paint+=copper*vec3(.243,.138,.032);
			}else if(layer==0){
				float colour=clamp(.711*warp.y+detail*.677+.36,.0,.93);
				vec3 slate=mix(vec3(.239,.231,.319),vec3(.513,.471,.426),colour);
				paint=mix(paint,slate,.714*(1.-cap)*(1.-copper));
				paint*=.961+.536*warp.x;
			}
			paint=mix(paint,glacier,cold*.821)*lightness;
			paint+=copper*vec3(.169,.091,.039)*(.614+.386*cleave);
			spark=.031+.917*copper+.273*cold;
			if(layer==2)spark+=.62;
		}
	}
	float sun=smoothstep(-.174,.981,dot(n,light)+detail*.483);
	vec3 shade=mix(vec3(.443,.516,.711),vec3(.676,.796,.894),dawn);
	vec3 warm=mix(vec3(.993,.878,.817),vec3(1.227,1.097,.94),dawn);
	vec3 lit=paint*mix(shade,warm,sun);
	if(!carried){
		float fall=smoothstep(3.417,17.3,eye.y);
		lit*=mix(vec3(1.),vec3(.491,.573,.714),fall);
	}
	float glint=pow(max(.0,dot(n,normalize(light+v))),layer==4?51.:26.);
	lit+=spark*glint*mix(vec3(.61,.783,.871),vec3(.931,.673,.33),copper)*.831;
	float sky=clamp(n.y,.0,1.);
	float ring=pow(1.-clamp(dot(n,v),.0,1.),3.);
	lit+=vec3(.259,.377,.479)*ring*(.117+.317*sky)*(.169+cold);
	// Pale night air below the overhang, and a line of warmer stone on
	// the exposed edge of the camp-side fracture.
	if(carried){
		float rim=1.-smoothstep(.761,1.414,p.y);
		lit+=rim*paint*vec3(.157,.102,.067);
		if(layer==8)lit+=paint*.312;
		else if(layer==3)lit+=paint*.093;
	}
	if((layer==8 || layer==10 || layer==12) && (bloom || carried)){
		float pulse=.763+.237*sin(TIME*3.761+p.x*3.41);
		float glow=layer==12?.449:.267;
		float tip=layer==10?smoothstep(.367,1.,UV.y):.817;
		lit+=paint*glow*(.591+.467*pulse)*tip+vec3(.088,.051,.019)*pulse;
	}
	float haze=smoothstep(5.,55.,length(eye));
	ALBEDO=mix(lit,mix(vec3(.324,.321,.461),vec3(.573,.707,.808),dawn),haze*.871);
}
