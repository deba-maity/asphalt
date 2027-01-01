shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// Each set is a single vertex-painted batch. Project detail in its own
// coordinate frame so the laid stone and woven borders follow the set.
uniform sampler2D stone_map : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D wood_map : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D carving : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D gallery : filter_linear_mipmap, repeat_disable;
uniform bool lit_floor = false;
uniform int place = 0;
uniform bool coronation = false;
uniform bool hall_fitting = false;
uniform mat4 hall_from_world;
varying vec3 pos;
varying vec3 sight;
varying vec3 world_n;

void vertex() {
	pos=VERTEX;
	if(hall_fitting) {
		// Repeated inlays need the same torch coordinates as the hall.
		// Their alpha stores a scenery slot rather than a flame marker.
		pos=(hall_from_world*MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		COLOR.a=1.;
	}
	sight=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	world_n=MODEL_NORMAL_MATRIX*NORMAL;
}

float line(float d,float width,float aa) {
	return 1.-smoothstep(width,width+aa,abs(d));
}

// A warm rim along one side of each ashlar course. Fade the joint
// before it becomes narrower than a pixel.
float blocks(vec2 uv,float grit) {
	vec2 cell=floor(uv);
	float chip=grit*.054;
	vec2 tile=fract(uv+chip);
	vec2 width=max(fwidth(uv),vec2(.003));
	vec2 join=1.-smoothstep(vec2(.007),vec2(.017)+width,min(tile,1.-tile));
	vec2 polish=1.-smoothstep(vec2(.006),vec2(.019)+width,abs(tile-vec2(.025,.96)));
	float stain=fract(dot(cell,vec2(.754877666,.56984029)));
	vec2 mortar=(.29*polish-.57*join)*(1.-smoothstep(vec2(.027),vec2(.24),width));
	return .925+.148*stain+mortar.x+mortar.y;
}

vec3 runner(vec3 base,vec2 p,float grain,float relief) {
	// Knotted border, chevrons and a repeating eight-petal lozenge.
	vec2 centre=vec2(p.x,mod(p.y+1.31,3.71)-1.855);
	float r=length(centre);
	float x=abs(p.x);
	float aa=max(.004,fwidth(r));
	float a=atan(centre.y,centre.x+.00001);
	float arc=.73+.231*cos(a*8.);
	float rim=line(r-arc,.024,aa)+line(r-.207,.018,aa)+line(r-1.112,.018,aa);
	float leaf=smoothstep(.02,.17,r)*(1.-smoothstep(arc-.03,arc+.04,r));
	float band=smoothstep(1.49,1.58,x);
	float border=line(x-1.58,.02,aa)+line(x-2.05,.023,aa)+line(x-1.76-.104*cos(p.y*8.4),.023,aa);
	vec3 thread=mix(vec3(.45,.19,.069),vec3(.947,.697,.34),clamp(.61+1.5*grain,.0,1.));
	base*=.87+.18*leaf+.31*band*relief;
	return mix(base,thread,clamp(.49*rim+.71*border+.27*band*relief,.0,.84));
}

void fragment() {
	vec3 view_dir=normalize(sight);
	vec3 normal=normalize(world_n+vec3(.00001));
	vec3 plane=normalize(cross(dFdx(sight),dFdy(sight))+vec3(.0000001));
	normal=normalize(mix(faceforward(normal,-view_dir,normal),faceforward(plane,-view_dir,plane),.61));
	float flatness=abs(plane.y);
	vec2 st=abs(plane.z)>abs(plane.x)?pos.xy:pos.zy;
	vec2 uv=flatness>.68?pos.xz:st;
	float distance_to_eye=length(sight);
	float gold=smoothstep(.462,.758,COLOR.r)*smoothstep(.073,.231,COLOR.g-COLOR.b);
	float relief=texture(carving,uv*vec2(.971,.69)).g;
	float grain=texture(stone_map,uv*.331).g-.437;
	float streak=texture(wood_map,uv*vec2(.315,.114)+grain*.13).g-.355;
	vec3 material=COLOR.rgb;
	vec3 key=normalize(vec3(-.361,.687,.63));
	float key_light=smoothstep(-.82,.93,dot(normal,key));
	float edge=pow(1.-clamp(dot(view_dir,normal),0.,1.),3.);
	float wear=1.+.871*grain+.61*streak;
	vec3 shade=vec3(.517,.602,.738)+key_light*vec3(.561,.471,.371);
	vec3 warm=vec3(1.,.569,.229);
	vec3 glint=vec3(.0);
	float base_ao=.57+.43*smoothstep(.0,.73,pos.y);

	if(place==0) {
		// Two rows of lamps and one pair of flames at the dais. Work
		// from the nearest repeat rather than iterating over all lamps.
		vec3 p=vec3(abs(pos.x),pos.y,pos.z);
		float bay=clamp(round((p.z+22.34)/4.74),0.,5.);
		vec3 ray=vec3(6.1,1.764,-22.34+bay*4.74)-p;
		vec3 near_seat=vec3(2.73,2.38,-21.11)-p;
		if(dot(near_seat,near_seat)<dot(ray,ray))ray=near_seat;
		float d2=dot(ray,ray);
		float light=1./(.64+.32*d2);
		float bounce=exp(-.381*dot(ray.xz,ray.xz));
		// Contact follows the four step heights as well as the runner.
		// The blue channel gates light from the nearest actual brazier.
		bool receiver=lit_floor && !hall_fitting && p.y<.731 && flatness>.92;
		vec3 floor_map=vec3(.0,.0,1.);
		if(receiver) {
			vec2 chart=(pos.xz+vec2(10.,26.))/vec2(20.,30.);
			floor_map=texture(gallery,chart).rgb;
			light*=.27+.73*floor_map.b;
			bounce*=.18+.82*floor_map.b;
		}
		float gold_face=.64+.36*max(.0,dot(normal,normalize(vec3(sign(pos.x),1.,.471))));
		float shine=pow(max(.0,dot(normal,normalize(view_dir+normalize(ray*vec3(sign(pos.x),1.,1.))))),19.);
		vec3 high=coronation?vec3(.857,.747,.647):vec3(.451,.495,.659);
		shade=high*(.52+.45*key_light)+warm*(.89*light+.164*bounce);
		float halo=exp(-.148*dot(p-vec3(.0,2.93,-23.58),p-vec3(.0,2.93,-23.58)));
		shade+=vec3(.697,.45,.251)*halo;
		glint=warm*((.31*light+.271)*shine+.18*edge)*gold_face*gold;
		float shaft=length(vec2(p.x-6.1,ray.z-.66));
		if(p.y<.032) {
			base_ao=(.29+.71*smoothstep(.44,1.51,shaft))*(.6+.4*smoothstep(.0,1.31,9.-p.x));
			if(p.x<2.15 && p.z>=-18.21 && p.z<2.81 && p.y>.013) {
				material=runner(material,pos.xz,grain,relief);
				shade+=vec3(.248,.097,.052);
			} else if(gold<.2) {
				wear*=blocks(uv*.5,grain);
				shade+=warm*(.12+.37*bounce);
				vec2 reflected=ray.xz+view_dir.xz*1.69;
				glint+=warm*(.22+.68*grain)*exp(-.79*dot(reflected,reflected));
			}
		} else {
			base_ao*=.74+.26*smoothstep(.0,1.12,8.-p.y);
			wear+=gold*(relief-.36)*.67;
			shade*=1.-gold*.142;
		}
		if(receiver) {
			vec3 sun=coronation?vec3(.852,.613,.286):vec3(.191,.319,.564);
			shade+=sun*floor_map.r;
			base_ao=(.973-.878*floor_map.g)*(.84+.16*base_ao);
			glint*=base_ao;
			if(p.x>2.17 || p.z< -18.21) {
				float sheen=pow(1.-abs(view_dir.y),3.);
				glint+=sun*floor_map.r*sheen*.257*base_ao;
			}
		}
	} else if(place==1) {
		bool timber=abs(pos.x)<2.889 && pos.y<6.57 && pos.z>1.053;
		if(timber && gold<.36){
			wear*=blocks(st*vec2(2.617,.067),grain)*(.93+1.264*streak);
		}else if(gold<.45 && pos.y<8.2 && flatness<.74 && abs(pos.x)>2.9) {
			vec2 course=st*vec2(.835,1.921);
			course.x+=.5*mod(floor(course.y),2.);
			wear*=blocks(course,grain);
			float foot=1.-smoothstep(.2,1.68,pos.y+grain*2.1);
			material=mix(material,vec3(.178,.206,.146),foot*.44);
		}
		float slot=abs(mod(abs(pos.x)+.09,6.)-3.);
		float shade_wall=.74+.26*smoothstep(.07,1.,slot+.34);
		shade*=shade_wall*(.68+.32*smoothstep(0.,.84,abs(pos.y-6.)));
		float depth=smoothstep(27.,71.,distance_to_eye);
		shade=mix(shade,vec3(.69,.749,.869),depth*.28);
	} else if(place==2){
		float seam=mod(uv.x+.21,.684);
		float stitch=line(seam-.036,.007,max(.009,fwidth(uv.x)));
		wear*=.89+.14*cos(uv.x*8.1+streak*1.31)+.097*sin(uv.y*6.86);
		wear+=.146*stitch+.19*(relief-.38);
		shade+=warm*.18;
	} else if(place>=4) {
		// Individually lifted spans use their own coordinates. Joints
		// are cut into the surface, never into the traversable plane.
		float wet=1.-smoothstep(-.86,-.06,pos.y+grain*.24);
		float splash=smoothstep(.21,.91,wet);
		shade=mix(shade,vec3(.248,.529,.572),splash*.83);
		base_ao=.66+.34*smoothstep(-.38,.0,pos.y);
		if(place==4){
			vec2 chip=mat2(vec2(.653,.562),vec2(-.562,.653))*uv+.28*grain;
			float fault=texture(wood_map,chip*vec2(.541,.211)).r;
			float speck=texture(stone_map,chip*2.78).g;
			float lip=min(1.011-abs(pos.x),1.342-abs(pos.z));
			float bevel=smoothstep(.002,.07,lip+.043*grain);
			float vein=smoothstep(.22,.39,fault+.136*(speck-.4));
			wear=(.68+vein*.327+2.16*grain+1.19*(speck-.447))*(.764+.236*bevel);
			material=mix(material,vec3(.154,.243,.119),.58*wet*vein);
			glint+=vec3(.113,.098,.069)*flatness*(1.-bevel);
		}else{
			vec2 bark=pos.y>.172?vec2(pos.x+pos.z*.36,pos.y):vec2(pos.x+pos.y,pos.z+pos.y*.17);
			float knots=texture(wood_map,bark*vec2(1.156,.339)).r;
			float grooves=texture(wood_map,bark*vec2(3.24,.617)+.05*grain).g;
			wear=.85+grain+1.73*(knots-.437)+1.242*(grooves-.344);
			if(place==6)wear+=.134*cos(34.*pos.z+.6*grooves);
			shade+=vec3(.193,.153,.082)*flatness;
		}
		gold=0.;
	} else {
		wear*=.91+1.21*streak+1.34*grain;
		shade+=vec3(.077,.107,.03)*smoothstep(.32,.85,normal.y);
	}
	float shine=pow(max(.0,dot(normal,normalize(key+view_dir))),23.);
	glint+=gold*(vec3(.996,.721,.367)*(shine*.76+edge*.19));
	vec3 result=material*shade*base_ao*clamp(wear,.37,1.43)+glint;
	if(COLOR.a<.2)result=mix(vec3(1.,.381,.069),vec3(1.,.981,.653),COLOR.g);
	else if(COLOR.a<.45)result=material*(.83+.46*grain);
	else if(distance_to_eye>27.)result=mix(result,vec3(.379,.374,.493),.67*smoothstep(27.,82.,distance_to_eye));
	ALBEDO=result;
}
