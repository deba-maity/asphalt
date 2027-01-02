// World-space wave fronts pass underneath the player. The projected shadow
// is also Simhika's way to the traveller. It is never a separate HUD cursor.
uniform float distance_run = 0.;
uniform float clock = 0.;
uniform float evening = 0.;
uniform sampler2D foam_map : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D reef_mask : hint_default_black, filter_linear, repeat_disable;
uniform bool inshore = false;
uniform float horizon_swell = 1.;
#include "res://mithila/space/scenery/sea_distance.gdshaderinc"
uniform vec3 shade = vec3(0.,0.,0.);
uniform vec3 pull = vec3(0.,0.,0.);
uniform vec2 island = vec2(0.,1000.);
uniform float shelf_rise=1.;

float tide_at(vec2 p,out vec3 gradient) {
	float a=p.y*.633+p.x*.253+clock*1.074;
	float b=p.x*.76-p.y*.48+clock*1.31;
	float c=(p.x+p.y)*.994-clock*.854;
	float f=.31*sin(a)+.179*sin(b)+.074*sin(c);
	float dx=.0784*cos(a)+.136*cos(b)+.0736*cos(c);
	float dz=.196*cos(a)-.086*cos(b)+.0736*cos(c);
	gradient=vec3(-dx,1.,-dz);
	return f;
}

vec3 water_surface(vec2 location, vec3 sight, vec3 geom, float crest, vec2 uv_run){
	vec2 rip=uv_run;
	float d=length(sight);
	vec2 wind=vec2(.024,-.039)*clock;
	float comb=texture(foam_map,rip*vec2(.053,.136)+wind).g-.437;
	float spray=texture(foam_map,rip*vec2(.227,.368)-wind*1.83+.27*comb).g-.437;
	// Advect short ripples along the larger wave slopes. Independent
	// detail in both axes keeps low views free of a regular crosshatch.
	float fold=dot(geom.xz,vec2(6.37,3.81))+crest*3.76;
	float tongue=sin(rip.y*3.271+rip.x*1.284+clock*1.969+fold+24.1*comb);
	float swash=clamp(.376*tongue+7.63*comb+4.18*spray,-1.,1.);
	// Keep the near wave fronts and the playable crest intact. Farther
	// out, reduce specular contrast as each swell occupies fewer pixels.
	// Carry the short ripples into the transition to the distant water.
	float offshore=ocean_view?smoothstep(18.,54.,d):.0;
	float texture_weight=mix(1.-smoothstep(9.,42.,d),.811,offshore);
	vec3 broad=mix(geom,vec3(.0,1.,.0),offshore*.498);
	vec3 n=normalize(broad+vec3(.067*swash+1.77*spray,0.,-.056*tongue+1.833*comb)*texture_weight);
	vec3 v=normalize(sight);
	float edge=pow(clamp(1.-dot(n,v),0.,1.),3.)*(1.-.491*offshore);
	float light=pow(max(0.,dot(n,normalize(v+vec3(-.47,.43,.771)))),62.)*(1.-.716*offshore);
	float height_signal=crest*(1.-.519*offshore)+(.08+.134*offshore)*swash;
	vec3 sea=mix(vec3(.019,.224,.281),vec3(.081,.562,.576),smoothstep(-.58,.61,height_signal));
	vec3 horizon=mix(vec3(.694,.799,.786),vec3(.362,.259,.402),evening);
	sea=mix(sea,vec3(.032,.081,.181)+vec3(.034,.114,.128)*crest,evening*.84);
	sea=mix(sea,horizon,edge*.68)+vec3(1.,.797,.49)*light*.839;
	// Break up the crests without shifting the wave or flight targets.
	float foam=smoothstep(.379,.59,crest+.096*swash+1.82*comb+.97*spray);
	foam*=.41+.59*smoothstep(-.08,.101,spray);
	sea*=1.+1.66*comb+.75*spray;
	// Shoaling water follows Mainaka's three palm terraces. Tie the broad
	// shelf to the island, with ripples and foam moving in the current.
	vec2 q=location-island;
	float breakers=0.;
	if(dot(q,q)<225.) {
		float coast=length(q*vec2(1.,1.073))-7.97;
		coast=min(coast,length(q-vec2(-5.79,1.85))-3.49);
		coast=min(coast,length(q-vec2(6.24,.64))-3.53);
		coast=min(coast,length(q-vec2(1.61,5.41))-3.47);
		// The four broken ribs use the bases in coast.breakers(). As the
		// peak emerges the shallows spread from the centre to the rocks.
		vec2 a=q-vec2(-7.13,-5.23);
		vec2 b=q-vec2(4.73,-7.04);
		vec2 c=q-vec2(8.93,2.67);
		vec2 e=q-vec2(-2.6,7.14);
		float ribs=min(min(length(a)-2.08,length(b)-2.35),
						min(length(c)-1.83,length(e)-1.73));
		float rough=texture(foam_map,q*.087+vec2(.137,.573)).r-.55;
		float shore=min(coast,ribs)+clamp(1.77*rough,-.61,.65);
		float surge=shore-.378*swash-.769*crest+1.52*comb+.961*spray+5.8*(1.-shelf_rise);
		float shoal=1.-smoothstep(-.63,3.49,surge);
		vec3 reef=mix(vec3(.049,.631,.563),vec3(.07,.249,.286),evening);
		sea=mix(sea,reef,.511*shoal*(1.-edge)*shelf_rise);
		// Moving waterline, short curling crests and gaps of clear water
		// between them. Concentrate spray on the upwind face of the ribs.
		float surge_time=1.67*clock+.571*q.x+.423*q.y+2.8*rough;
		float churn=smoothstep(-.072,.121,spray+comb+.049*swash);
		float lace=1.-smoothstep(.0,.46,abs(surge-.418-.576*sin(surge_time)));
		float white=1.-smoothstep(-.37,1.38,surge);
		float windward=.5-.5*sin(surge_time*.729+q.x*.749+1.42*q.y);
		float spray_zone=1.-smoothstep(.1,1.18,ribs);
		float streak=smoothstep(.132,.857,windward+.63*churn+rough);
		breakers=(white*(.071+.774*churn)+lace*(.39+.33*churn))*streak;
		// At first contact only the crown and the two highest ridges
		// break the surface. Follow the spreading wash out from them.
		float rise=1.-smoothstep(.41,.99,shelf_rise);
		float collar=abs(surge-.284-.53*sin(q.x+1.32*q.y+clock*1.81));
		float rush=(1.-smoothstep(.0,1.348,collar))*(.41+.483*churn);
		breakers=min(.921,breakers+spray_zone*.511*churn)*shelf_rise+rise*rush;
		breakers=min(.956,breakers);
		sea*=1.-.24*spray_zone*shelf_rise;
	}
	vec3 spume=mix(vec3(.856,.952,.964),vec3(.514,.576,.726),evening);
	sea=mix(sea,spume,max(breakers,foam*.742));
	if(pull.z>.001){
		vec2 delta=location-pull.xy;
		float radius=length(delta);
		vec2 axis=delta/max(radius,.001);
		vec2 curl=vec2(axis.x*axis.x-axis.y*axis.y,2.*axis.x*axis.y);
		float theta=radius*1.476-clock*2.217+comb*3.74+.062*swash;
		float streak=dot(curl,vec2(cos(theta),sin(theta)));
		float eye=1.-smoothstep(.42,4.29,radius);
		float ring=.49+.51*sin(4.7*radius+clock*5.1);
		float undertow=eye*(.676+.314*streak+.327*ring);
		vec3 deep=mix(vec3(.064,.037,.101),vec3(.457,.073,.196),ring);
		sea=mix(sea,deep,clamp(undertow*pull.z,.0,.927));
		sea+=vec3(.327,.336,.427)*smoothstep(.87,1.08,streak+.187*swash)*eye*pull.z;
	}
	vec2 shadow=(location-shade.xy)/vec2(1.21,2.19);
	sea*=1.-.67*shade.z*(1.-smoothstep(.26,1.02,length(shadow)));
	if(ocean_view){
		// A look sideways from a high or off-centre camera can meet the
		// square edge well before the usual far fog. Fade by both measures.
		float radius=length(location);
		float extent=max(max(abs(location.x),abs(location.y)),radius*.925);
		float cover=smoothstep(23.,81.,d);
		cover=mix(cover,1.,smoothstep(41.,73.,extent)*smoothstep(18.,39.,d));
		if(inshore || abs(location.x)>34.){
			vec2 wavering=location+vec2(.71*crest+1.132*spray,1.397*comb+.34*swash);
			vec2 ledge=texture(reef_mask,.5+wavering/156.).rg;
			float bank=ledge.r;
			float shelf=smoothstep(.024,.662,bank);
			vec3 azure=mix(vec3(.067,.604,.549),vec3(.139,.311,.377),evening);
			sea=mix(sea,azure,.537*shelf);
			sea*=1.-ledge.g*mix(.397,.196,evening);
			float churn=bank-.781-.112*crest-.917*spray-.659*comb;
			float lip=1.-smoothstep(.013,.239,abs(churn));
			float lash=1.-smoothstep(.0,.069,abs(churn+.164+.071*swash));
			float curl=smoothstep(-.277,.263,5.327*comb+2.989*spray+.367*crest+.23*swash);
			float wake=lip*(.128+.51*curl)+lash*(.034+.293*curl);
			sea=mix(sea,spume,min(.792,wake));
		}
		if(cover>.0){
			vec3 remote=distant_sea(location+sight.xz,max(.001,sight.y+crest*horizon_swell),
				-v,evening,clock,distance_run);
			sea=mix(sea,remote,cover);
		}
		return sea;
	}
	// Keep water visible between the islands when looking down from
	// the flight deck. The normal low camera still fades at 74 metres.
	float high_view=smoothstep(17.,30.,sight.y);
	return mix(sea,horizon,smoothstep(38.+high_view*13.,74.+high_view*24.,d));
}
