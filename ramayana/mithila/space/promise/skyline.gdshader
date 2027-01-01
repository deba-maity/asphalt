shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

// Draw distant buildings and groves as opaque, depth-tested geometry.
// Alpha identifies bark (.004), carvings (.008), rock (.012), alpine rock (.016),
// conifers (.02), broadleaf sprays (.027),
// masonry (.035), timber bays (.039), tiles (.043), paving (.047),
// woven textiles (.051), palm (.055), pennants (.059) and lamps (.061 and above).
uniform float dusk = 0.;
uniform float reach = 183.;
uniform float fire = 0.;
uniform sampler2D canopy : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D branches : source_color, filter_linear_mipmap, repeat_disable;
varying vec3 world_point;
varying vec3 local_point;
varying float street;
#include "res://mithila/space/promise/greystone.gdshaderinc"

void vertex(){
	local_point=VERTEX;
	if(COLOR.a>.056 && COLOR.a<.061){
		float wave=TIME*2.11+MODEL_MATRIX[3].x*.371-UV.x*4.7;
		VERTEX.y+=UV.x*(.173*sin(wave)+.047*cos(1.81*wave));
		VERTEX.z+=UV.x*.214*cos(wave*1.23);
	}else if(COLOR.a>.053 && COLOR.a<.056){
		float tide=sin(TIME*1.919+VERTEX.x*.513+VERTEX.z*.149);
		VERTEX+=vec3(.14,.089,.039)*tide*UV.y*UV.y;
	}else if(COLOR.a>.018 && COLOR.a<.023){
		float wind=sin(VERTEX.x*.153+VERTEX.z*.219+.893*TIME);
		float branch=cos(VERTEX.y*1.377+VERTEX.x*.937+1.472*TIME);
		VERTEX+=vec3(.094*wind,.037*branch,.053*wind)*UV.y;
	}else if(COLOR.a>.023 && COLOR.a<.032){
		float weight=1.-fract(UV.y*4.);
		float gust=sin(dot(VERTEX.xz,vec2(.442,.731))+TIME*.903);
		float curl=sin(dot(VERTEX.xz,vec2(1.049,-1.378))+TIME*1.697);
		VERTEX+=vec3(gust+.32*curl,-.12*gust*gust,.35*gust+.24*curl)*(.119*weight);
	}
	world_point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	street=floor(dot(MODEL_MATRIX[3].xz,vec2(.359,.272)));
}

vec3 arcade(vec3 wall,vec2 uv,float antialias,float evening,float burning){
	vec2 bay=fract(uv)-.5;
	float stone=abs(bay.y);
	float crown=length(vec2(bay.x,1.235*max(.0,bay.y-.108)))-.201;
	float shape=max(crown,-bay.y-.251);
	float aperture=1.-smoothstep(-antialias,antialias,shape);
	float arch=1.-smoothstep(.036-antialias,.057+antialias,abs(shape-.043));
	float inlay=1.-smoothstep(.0,.021+antialias,abs(shape-.114));
	float ledge=smoothstep(.418-antialias,.442+antialias,stone);
	float lintel=smoothstep(.414,.5,stone);
	float framed=1.-smoothstep(.19,.433,antialias);
	float id=fract(sin(dot(floor(uv),vec2(11.411,37.657))+street*1.93)*365.29);
	float warm=smoothstep(.731-.081*burning,.743-.081*burning,id)*(.041+.653*evening);
	vec3 gold=vec3(.911,.529,.173);
	float fret=max(abs(fract((bay.x-bay.y)*7.)-.5),abs(fract((bay.x+bay.y)*7.)-.5));
	float carved=smoothstep(.371,.42+antialias,fret)*(1.-smoothstep(.039,.069,antialias));
	vec3 gallery=wall*(.187+.12*id)+vec3(.018,.014,.022)+gold*warm;
	gallery=mix(gallery,wall*.504,carved*.527);
	vec3 moulding=wall*(1.-.35*ledge+.423*lintel-.271*smoothstep(.329,.498,bay.y));
	moulding+=arch*wall*.291+inlay*gold*.741*dot(wall,vec3(.333));
	moulding+=gold*warm*.272*(1.-smoothstep(.0,.281,abs(shape)));
	return mix(wall,mix(moulding,gallery,aperture),framed);
}

vec3 carvings(vec3 base,vec2 uv,float aa){
	vec2 arc=abs(fract(uv)-.5);
	float course=fract(uv.y*5.);
	float joint=1.-smoothstep(.0,.051+aa*5.,min(course,1.-course));
	float lobe=abs(arc.x+arc.y*arc.y*.817-.198);
	float gold=1.-smoothstep(.019,.072+aa,lobe);
	float flute=1.-smoothstep(.0,.094+aa,arc.x);
	vec3 tint=base*vec3(1.339,.873,.416);
	vec3 stone=mix(base,tint,gold);
	stone*=.937+.149*flute-.197*joint+.079*course;
	return mix(base,stone,1.-smoothstep(.087,.261,aa));
}

// Door frames, carved latticework and recessed upper shutters share authored
// timber bays. A different set lights up on each street at dusk.
vec3 shutter(vec3 plaster,vec2 uv,float aa,float evening){
	vec2 bay=fract(uv);
	float x=bay.x-.5;
	float id=fract(sin(dot(floor(uv),vec2(18.447,37.19))+street*2.147)*718.356);
	float entry=(1.-step(1.,uv.y))*(1.-step(72.,uv.x))*(1.-step(.5,abs(mod(floor(uv.x),3.)-1.)));
	float low=.283-.283*entry;
	float width=.192+.07*entry+.021*id;
	float peak=.763+.096*(1.-smoothstep(.036,width,abs(x)));
	vec2 frame=vec2(abs(x)-width,max(bay.y-peak,low-bay.y));
	float pane=max(frame.x,frame.y);
	float reveal=1.-smoothstep(-aa,aa,pane);
	float edge=1.-smoothstep(.041-aa,.052+aa,pane);
	float lip=max(frame.x-.031,abs(frame.y-.072)-.029);
	float trim=1.-smoothstep(-aa,aa,lip);
	float timber=1.-smoothstep(.0,.027+aa,min(bay.x,1.-bay.x));
	timber=max(timber,1.-smoothstep(.045,.06+aa,1.-bay.y));
	vec3 wood=plaster*vec3(.392,.241,.182);
	vec3 outer=mix(plaster,wood,timber);
	outer=mix(outer,wood*1.33,edge);
	outer+=trim*plaster*.512;
	outer*=1.-.30*smoothstep(.669,.981,bay.y);
	float split=1.-smoothstep(.009,.018+aa,abs(x));
	float crossbar=1.-smoothstep(.009,.022+aa,abs(bay.y-.638));
	float stripe=abs(fract(x*11.)-.5);
	float plank=1.-smoothstep(.031,.072+aa*9.,stripe);
	vec2 weave_cell=abs(fract(vec2(x+bay.y,x-bay.y)*7.831)-.5);
	float grille=(1.-smoothstep(.043,.113+aa*5.,min(weave_cell.x,weave_cell.y)))*
		(1.-smoothstep(.047,.119,aa));
	float closed=smoothstep(.601,.658,id)+.37*entry;
	vec3 recess=wood*(.38+.79*closed-.17*plank);
	vec3 lamp=vec3(.891,.416,.121)*(.067+.933*evening)*smoothstep(.319,.432,id)*(1.-.827*step(.596,id));
	recess+=lamp*(1.-.391*grille)*(.524+.476*smoothstep(.216,.781,bay.y));
	recess=mix(recess,wood,max(split,crossbar));
	vec3 result=mix(outer,recess,reveal);
	float frieze=1.-smoothstep(.011,.018+aa,abs(bay.y-.897));
	float tooth=abs(fract(uv.x*7.)-.5);
	frieze+=.63*(1.-smoothstep(.007,.019+aa,abs(bay.y-.051-.071*tooth)));
	result+=plaster*vec3(.456,.317,.13)*frieze*(1.-edge);
	result*=.669+.331*smoothstep(.0,.117,bay.y);
	return mix(plaster*.867,result,1.-smoothstep(.128,.417,aa));
}

vec3 clay(vec3 base,vec2 uv,float aa){
	vec2 tile=uv*vec2(4.351,4.107);
	float row=floor(tile.y);
	tile.x+=mod(row,2.)*.471;
	vec2 cell=fract(tile);
	float wear=fract(sin(dot(floor(tile),vec2(7.983,4.109)))*189.821);
	float lap=smoothstep(.0,.107,cell.y)*(1.-.398*smoothstep(.817,1.,cell.y));
	float rib=.51+.49*cos(6.283*cell.x);
	float shade=(.791+.314*lap+.132*wear)*(.753+.388*rib);
	return base*mix(.983,shade,1.-smoothstep(.041,.189,aa));
}

vec3 weave(vec3 dye,vec2 uv,float aa){
	vec2 edge=abs(uv-.5);
	float band=max(edge.x,edge.y);
	float stripe=1.-smoothstep(.009,.016+aa,abs(abs(band-.436)-.021));
	vec2 cell=abs(fract(uv*vec2(8.,7.))-.5);
	float brocade=(1.-smoothstep(.097,.176+aa*3.,cell.x+cell.y))*(1.-smoothstep(.012,.037,aa));
	float r=length(edge);
	float tips=abs(edge.x*edge.x-edge.y*edge.y)/max(.001,r*r);
	float bud=r-.161-.093*abs(2.*tips*tips-1.);
	float gold=1.-smoothstep(.013,.027+aa,abs(bud));
	float leaf=1.-smoothstep(.0,.031+aa,abs(r-.089));
	float motif=max(max(stripe,brocade),max(leaf,gold));
	return mix(dye,vec3(.946,.698,.323)*(1.-.601*dusk),.91*motif);
}

void fragment(){
	vec3 delta=CAMERA_POSITION_WORLD-world_point;
	vec3 normal=normalize(cross(dFdx(world_point),dFdy(world_point)));
	if(dot(normal,delta)<0.)normal=-normal;
	float sun=max(0.,dot(normal,normalize(vec3(-.42,mix(.48,.189,dusk),.72))));
	float upward=clamp(normal.y*.5+.5,0.,1.);
	vec3 sunlight=vec3(.33,.374,.435)+vec3(.196,.19,.207)*upward+sun*vec3(.83,.705,.454);
	vec3 moonlight=vec3(.135,.171,.246)+vec3(.06,.053,.1)*upward+sun*vec3(.241,.171,.147);
	vec3 color=COLOR.rgb*mix(sunlight,moonlight,dusk);
	float detail=texture(canopy,world_point.xz*.071+world_point.y*vec2(.119,-.074)).g;
	float filter_size=max(.012,.53*length(fwidth(UV)));
	bool spray=COLOR.a>.023 && COLOR.a<.032;
	if(spray){
		vec4 leaves=texture(branches,UV);
		if(leaves.a<.283)discard;
		float sky=clamp(.71*COLOR.g+.29*upward+.12*sun,.0,1.);
		vec3 sky_light=mix(vec3(.467,.526,.731),vec3(1.283,1.215,1.081),sky);
		vec3 green=leaves.rgb*sky_light*mix(vec3(.471),vec3(1.354),COLOR.rgb);
		color=green*mix(vec3(1.),vec3(.32,.441,.71),dusk);
	}else if(COLOR.a>.018 && COLOR.a<.023){
		// Interleaved shoots reach along each plume. Resolve individual
		// twigs when close and a continuous silhouette across the valley.
		float lateral=abs(UV.x);
		float axis=UV.y-.219*lateral;
		vec2 atlas=(vec2(2.5,3.98)+vec2(.475*UV.x,-.953*UV.y))*.25;
		vec4 fern=texture(branches,atlas);
		float twig=1.-smoothstep(.073,.294,filter_size);
		float point=UV.y*UV.y;
		float edge=.879-.543*point*point+.377*(detail-.366);
		edge+=twig*(fern.a-.741)*.824;
		if(lateral>edge || axis<-.019)discard;
		vec2 plane=vec2(local_point.x+.573*local_point.z,local_point.y+.348*local_point.z);
		float leaf=texture(canopy,plane*.631).g;
		float value=smoothstep(.239,.681,.487*detail+.381*leaf+.631*fern.g-.156);
		value+=.316*(texture(canopy,plane*1.269).g-.437);
		float direct=.241*upward+.28*sun+.312*value+.314*UV.y;
		vec3 light=mix(vec3(.374,.494,.593),vec3(1.279,1.173,.936),direct);
		color=COLOR.rgb*light*mix(vec3(.94,1.,1.12),vec3(.336,.441,.634),dusk)*(.697+.713*value);
	}else if(COLOR.a>.01 && COLOR.a<.018){
		vec3 surface=greystone(canopy,local_point,normal,COLOR.rgb,step(.014,COLOR.a),UV.x);
		color=surface*mix(sunlight,moonlight,dusk);
	}else if(COLOR.a>.032 && COLOR.a<.038){
		color=arcade(color*(.884+.271*detail),UV,filter_size,dusk,fire);
	}else if(COLOR.a>.038 && COLOR.a<.041){
		color=shutter(color*(1.047+.391*detail),UV,filter_size,dusk);
	}else if(COLOR.a>.041 && COLOR.a<.045){
		color=clay(color*(.913+.373*detail),UV,filter_size);
	}else if(COLOR.a>.049 && COLOR.a<.053){
		color=weave(color,UV,filter_size);
	}else if(COLOR.a>.053 && COLOR.a<.056){
		float width=abs(UV.x);
		float row=UV.y-width*.067;
		float fibre=abs(fract(19.457*row+.318*UV.x+detail*.291)-.5);
		float close=1.-smoothstep(.119,.543,filter_size);
		if(width>.93-.62*UV.y*UV.y*UV.y-.081*close || row<-.013)discard;
		if(width>.13 && fibre<close*(.043+.086*width))discard;
		float main_rib=1.-smoothstep(.026,.113,width);
		vec3 green=COLOR.rgb*(.674+.426*upward+.317*sun+.21*fibre);
		color=(green+main_rib*vec3(.194,.157,.037))*mix(vec3(1.),vec3(.271,.394,.612),dusk);
	}else if(COLOR.a>.006 && COLOR.a<.01){
		color=carvings(color*(.81+.472*detail),UV,filter_size);
	}else if(COLOR.a<.01){
		color*=.895+.254*detail;
	}
	float ember=fire*(.267+.47*max(0.,normal.z)+.36*(1.-upward));
	color+=ember*vec3(.243,.069,.016);
	vec2 block=world_point.xz*vec2(.81,1.28);
	vec2 uv=abs(fract(block)-.5);
	vec2 joint=smoothstep(vec2(.415),vec2(.47)+fwidth(block),uv);
	if(COLOR.a>.045 && COLOR.a<.049){
		vec2 lane=mod(world_point.xz-vec2(1.721,-14.583)+vec2(2.24,2.316),vec2(4.48,4.632))-vec2(2.24,2.316);
		float lamp=exp(-.641*dot(lane,lane));
		color+=COLOR.rgb*vec3(.329,.23,.191)*(.31+detail)+vec3(.275,.127,.053)*lamp;
		color*=1.-.18*max(joint.x,joint.y);
	}
	float lit=COLOR.a>.061 ? COLOR.a : 0.;
	color=mix(color,vec3(1.,.649,.264)*(.819+.53*dusk),lit);
	float dist=length(delta);
	float haze=.042+.653*smoothstep(.112*reach,1.178*reach,dist);
	vec3 air=mix(vec3(.703,.714,.675),vec3(.213,.206,.30)+fire*vec3(.26,.073,.022),dusk);
	bool branch=(COLOR.a>.018 && COLOR.a<.023) || (COLOR.a>.053 && COLOR.a<.056);
	if(spray || (COLOR.a>.002 && COLOR.a<.007) || branch){
		float low=1.-smoothstep(2.,16.,world_point.y);
		haze=.084+.413*smoothstep(27.,167.,dist)+.124*low;
		air=mix(vec3(.497,.623,.639),vec3(.218,.238,.347),dusk);
	}
	ALBEDO=mix(color,air,haze*(1.-.33*lit));
}
