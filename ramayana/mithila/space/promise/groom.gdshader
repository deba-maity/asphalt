shader_type spatial;
render_mode unshaded,cull_disabled;
#include "res://mithila/space/promise/lamplight.gdshaderinc"
#include "res://mithila/space/promise/occluders.gdshaderinc"

// The beard and brow are separate meshes. Keep the roots seated through
// the same sculpt as the face, after their speech offsets have been applied.
const bool videha=false;
const bool princess=false;
const vec3 corneal_centre=vec3(.02947,.09115,.07908);
#include "res://mithila/space/kosala/lineage.gdshaderinc"

uniform sampler2D strands : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 anchors[10];
uniform vec3 trail=vec3(.0);
uniform float grey=0.;
// Head-local length, flare and colour. Preserve the animated lip roots.
uniform vec3 beard_cut=vec3(0.);
uniform float silver_body=0.;
uniform vec3 court_silver=vec3(0.);
varying vec3 surface;
varying vec3 along;
varying vec3 sight;
varying vec3 tint;
varying vec2 lock_uv;
varying vec3 falloff;
varying vec2 silver_fill;

void vertex(){
	int k=clamp(int(UV2.x),0,9);
	vec3 shifted=mix(anchors[k],anchors[1],fract(UV2.x));
	float fall=smoothstep(.006,.061,-VERTEX.y);
	float free_end=max(fall,UV2.y*.81)*smoothstep(.021,.067,VERTEX.z);
	VERTEX.y-=beard_cut.x*free_end;
	VERTEX.x*=1.+beard_cut.y*free_end;
	VERTEX.z+=beard_cut.x*.22*free_end*free_end;
	VERTEX+=shifted+trail*UV2.y;
	falloff=vec3(0.);
	silver_fill=vec2(0.);
	if(sculpted){
		VERTEX=facial_structure(VERTEX);
		// The free wave turns inward from the cheeks under the chin.
		// Keep the patch below the lip clear even when he is speaking.
		float long_hair=smoothstep(.003,.022,beard_cut.x);
		float sweep=free_end*long_hair;
		float curl=VERTEX.x*139.+VERTEX.y*77.;
		VERTEX.x+=sweep*(.0028*sin(curl)+.0013*cos(2.41*curl));
		VERTEX.x+=sweep*.0027*sin(VERTEX.y*107.);
		VERTEX.z+=sweep*(.0014*cos(curl)+.0033*smoothstep(.0,.062,-VERTEX.y));
		// Silver runs from the temple into the sage's knot. Ease the
		// upper coils off centre, leaving the tied base on the scalp.
		float coils=long_hair*smoothstep(.173,.215,VERTEX.y);
		VERTEX.x+=coils*.0058;
		VERTEX.y+=coils*(.0039*sin(113.*VERTEX.z+47.*VERTEX.x)+.0031);
		float under=smoothstep(.021,.084,VERTEX.z)*(1.-smoothstep(.051,.085,VERTEX.y));
		float jaw=1.-smoothstep(.0,.074,abs(VERTEX.x));
		float shadow=1.-smoothstep(.068,.105,VERTEX.z);
		falloff=vec3(under,jaw,shadow);
		if(court_silver.x>.0){
			// The reflected sky turns around whole curls, even when a
			// strand becomes smaller than a pixel. The fine lobes still
			// follow the actual direction of each hair in fragment().
			bool beard=k>=1 && k<=3;
			bool brow=k==6 || k==7;
			float crown=smoothstep(.12,.205,VERTEX.y);
			vec3 bend=vec3(VERTEX.x*15.,.09-.72*fall,max(.21,(VERTEX.z-.052)*14.));
			if(k==0){
				bend=vec3(VERTEX.x*13.,.08+.56*crown,(VERTEX.z-.01)*11.);
			}
			vec3 hull=normalize(MODEL_NORMAL_MATRIX*bend);
			float sky=.803+.257*dot(hull,vec3(-.46,.72,.55));
			float phase=VERTEX.x*183.+1.61*sin(77.*VERTEX.y+.87*sin(VERTEX.x*69.));
			float ripple=.938+.101*cos(phase)+.051*sin(phase*2.34+VERTEX.y*65.);
			float lining=.931+.069*smoothstep(.54,.99,COLOR.g);
			float silver=court_silver.z;
			float weight=brow?.68:.53;
			if(beard){
				silver=court_silver.x;
				lining*=1.-.16*shadow;
				weight=.864;
			}else if(k==0){
				silver=court_silver.y*(1.-.09*crown);
				weight=.664-.048*crown;
				// Follow the horizontal turns of the sage's high knot.
				// Keep the underside of each turn and its binding dark.
				float turn=VERTEX.y*352.-1.39*sin(VERTEX.z*82.+VERTEX.x*64.);
				float coil=coils*smoothstep(.39,.83,COLOR.g);
				silver*=1.+coil*(.251+.099*cos(turn));
				weight+=.107*coil;
			}
			silver_fill=vec2(sky*silver*ripple*lining,weight);
		}else{
			vec3 roundness=vec3(VERTEX.x*18.,-.22,(VERTEX.z-.052)*17.);
			vec3 up=normalize(MODEL_NORMAL_MATRIX*normalize(roundness));
			float broad=.78+.21*dot(up,vec3(-.47,.69,.55));
			float body=k>=1 && k<=3 ? 1. : (k==0?.146*long_hair:.17);
			float lining=1.-.34*shadow;
			silver_fill=vec2(broad*mix(lining,1.26,coils),body+.48*coils);
		}
	}
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	surface=MODEL_NORMAL_MATRIX*NORMAL;
	along=MODEL_NORMAL_MATRIX*TANGENT;
	sight=CAMERA_POSITION_WORLD-p;
	lock_uv=UV;
	tint=vec3(1.);
	if(sunset>.001)tint=lit_at_dusk(p,normalize(surface),normalize(sight),TIME,.19);
	vec2 light=actor_light(p,normalize(surface),.36);
	tint*=sqrt(max(.05,light.x))*(.66+.34*light.y);
}

void fragment(){
	vec3 v=normalize(sight);
	vec3 n=normalize(surface);
	vec3 strand=normalize(along);
	vec3 axis=normalize(cross(n,strand));
	vec3 sample_hair=texture(strands,lock_uv).rgb;
	vec3 locks=texture(strands,lock_uv*vec2(.51,.791)+vec2(.32,.451)).rgb;
	sample_hair=mix(sample_hair,locks,.46);
	n=normalize(n+axis*(sample_hair.g-.5)*.74);
	vec3 key=normalize(vec3(-.46,.72,.55));
	float face=clamp(dot(n,v),.0,1.);
	float side=.5+.5*dot(n,key);
	// Streaks at the temples of the second visitor to Janaka's court.
	float melanin=clamp(mix(COLOR.r,.77,grey*smoothstep(.22,.79,sample_hair.r))+beard_cut.z,0.,1.);
	vec3 base=mix(vec3(.084,.061,.047),vec3(.87,.825,.769),melanin);
	float detail=clamp(.01+1.83*sample_hair.r,.43,1.43);
	if(sculpted){
		// Silver is clearest along the outside locks. Broad shadow runs
		// down the lining so a beard still reads as one mass from afar.
		float exposed=smoothstep(.56,.98,COLOR.g);
		float fill=mix(.64,.88,exposed);
		float clump=falloff.x*(.28+.44*falloff.y+.28*falloff.z);
		float strand_tone=mix(.17,.76,smoothstep(.13,.95,melanin));
		float pale=mix(melanin,strand_tone,.48*clump);
		vec3 chestnut=vec3(.046,.034,.026);
		vec3 pewter=mix(vec3(.492,.475,.453),vec3(.757,.731,.704),exposed);
		base=mix(chestnut,pewter,pale);
		base*=mix(1.,fill*(1.-.29*falloff.z),clump);
		detail=mix(detail,.88+.17*locks.r,.44+.34*clump);
	}
	// A wider curl breaks into fine fibres as it approaches the camera.
	float thread=lock_uv.x*3012.+3.6*sin(lock_uv.y*49.+lock_uv.x*78.);
	float visible=1.-smoothstep(.88,3.54,fwidth(thread));
	detail*=1.+(.224*cos(thread)+.118*sin(thread*1.74)) * visible;
	float grazing=pow(1.-face,3.);
	float t=dot(strand,normalize(v+key));
	float first=pow(max(.0,1.-t*t),42.);
	float second=pow(max(.0,1.-(t+.21)*(t+.21)),18.);
	float sparkle=(.69*first+.31*second)*smoothstep(.47,.91,side);
	float veil=.336+.677*COLOR.g;
	vec3 ambient=mix(vec3(.594,.585,.606),vec3(1.054,1.012,.97),smoothstep(.07,.84,side));
	vec3 gloss=vec3(.14,.125,.109)*sparkle+.105*grazing*vec3(.94,.89,.86);
	// A grey hair transmits more skylight than a dark moustache.
	// Roll the glint along the lock instead of lighting its root white.
	vec3 window=normalize(vec3(.641,.474,-.72));
	float through=dot(strand,normalize(v+window))-.108;
	float sheen=exp2(-39.*through*through);
	float lit=smoothstep(-.315,.65,dot(n,window));
	float silver=smoothstep(.32,.93,melanin);
	float broken=clamp(.811+.814*(sample_hair.r-.426),.34,1.12);
	gloss+=vec3(.117,.156,.193)*lit*(.37+.63*silver)*broken*(.63*sheen+.55*grazing);
	vec3 edge=mix(vec3(.167,.123,.081),vec3(.197,.153,.114),silver);
	gloss+=edge*grazing*(.16+.84*side)*broken;
	if(sculpted){
		// Attenuate individual glints at a distance. Keep the wrap of the
		// much broader reflected sky around the cheek and temple.
		float wrap=.5+.5*dot(n,vec3(-.773,.542,.321));
		float lit_tips=smoothstep(.24,.93,COLOR.b)*smoothstep(.56,.98,COLOR.g);
		gloss*=.46+.23*visible;
		gloss+=vec3(.067,.077,.088)*silver*wrap*lit_tips;
	}
	float shadow=1.-smoothstep(.041,.572,COLOR.g);
	base*=mix(vec3(1.),vec3(.735,.79,.843),shadow*silver);
	vec3 light=tint*(base*ambient*detail+gloss*veil)*veil;
	if(court_silver.x>.0){
		// Warm skin bounce near the root merges with the silver tips.
		// Keep the broad light independent of individual card normals.
		vec3 colour=mix(vec3(1.,.841,.732),vec3(.983,.946,.889),silver);
		vec3 bounce=mix(vec3(.95,.954,.953),vec3(.85,.672,.519),sunset);
		float thread_light=.915+.104*melanin+.08*sample_hair.r;
		vec3 mass=colour*mix(bounce,tint,.32)*silver_fill.x*thread_light;
		light=mix(light,mass,silver_fill.y);
	}else if(silver_body>.0){
		float wave=.9+.12*melanin+.06*sample_hair.r;
		vec3 diffuse=vec3(.921,.912,.877)*silver_fill.x*wave*silver_body;
		// Warm bounce in the royal torchlight, pale sky on the road.
		vec3 fill=mix(vec3(.751,.783,.826),vec3(.78,.614,.523),sunset);
		diffuse*=mix(fill,tint,.49);
		light=mix(light,diffuse,.537*silver_fill.y);
	}
	// Retain individual silver strands on the firelit side as well.
	vec3 peak=max(vec3(.0),light-.717);
	ALBEDO=light-peak+peak/(1.+2.41*peak);
}
