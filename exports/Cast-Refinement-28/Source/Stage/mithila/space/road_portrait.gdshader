shader_type spatial;
render_mode unshaded, cull_back;

#include "res://mithila/space/promise/lamplight.gdshaderinc"
#include "res://mithila/space/promise/reflection.gdshaderinc"

uniform bool chased = false;
uniform bool set_stones = false;
uniform bool janaki_metal = false;
uniform int ceremony_item=0;
uniform bool plait_flowers = false;
uniform bool separate_pendant = false;
uniform vec3 jewel_tone = vec3(.019,.339,.239);
varying vec3 position;
varying vec3 light_normal;
varying vec3 to_camera;
varying vec3 fire_response;
const vec3 SUN = vec3(-.46,.72,.55);

void vertex() {
	// When a Bell attachment is fitted, collapse only the original drop.
	if(separate_pendant && COLOR.b<.5)VERTEX=vec3(0.);
	position=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	light_normal=MODEL_NORMAL_MATRIX*NORMAL;
	to_camera=CAMERA_POSITION_WORLD-position;
	fire_response=vec3(1.);
	if (sunset>.001) {
		fire_response=lit_at_dusk(position,normalize(light_normal),normalize(to_camera),TIME,.95);
	}
}

// Shallow, double-line tooling across the edge of the hoop and the rolled
// lips of the knot beads. Integrate it into a plain edge at distance.
float chasing(vec2 coord) {
	float ink=0.;
	if (coord.y>3.99) {
		float crown=1.-cos(coord.y*6.283185);
		float x=abs(fract(coord.x*2.)-.5);
		float mobile=1.-smoothstep(.026,.127,fwidth(coord.x));
		float border=1.-smoothstep(.011,.042,abs(x-.19));
		float petals=pow(.5+.5*cos(coord.y*144.513+4.*sin(coord.x*12.566)),3.);
		ink=mobile*smoothstep(.09,.72,crown)*(.29*border+.108*petals*(1.-smoothstep(.07,.16,x)));
	} else if (coord.y>1.99) {
		float u=abs(coord.y-2.5);
		float mobile=1.-smoothstep(.035,.27,fwidth(coord.y));
		ink=.186*mobile*(1.-smoothstep(.01,.06,abs(u-.312)));
	}
	return 1.-ink;
}

void fragment() {
	vec3 n=normalize(light_normal);
	float spread=length(fwidth(n));
	float integrate=smoothstep(.185,.792,spread);
	vec3 eye=normalize(to_camera);
	vec3 r=reflect(-eye,n);
	float nv=clamp(dot(n,eye),0.,1.);
	// Polished metal reflects the actual tree line, sandstone or canopy.
	// Restore sky range and combine it with the direct sun separately.
	vec3 world=nearby_light(r);
	// A seed smaller than a few pixels reflects many directions inside
	// each sample. Preserve its mean radiance as the specular lobe widens.
	world=mix(world,vec3(.499,.432,.338),integrate*.78);
	float value=dot(world,vec3(.26,.59,.15));
	vec3 light=mix(world,vec3(value),.48);
	vec3 tint=mix(vec3(.96,.604,.216),vec3(.99,.91,.72),pow(1.-nv,4.));
	float upper=smoothstep(-.30-.69*integrate,.60+.49*integrate,r.y);
	float floor_glow=1.-smoothstep(-.98-.35*integrate,-.34+.43*integrate,r.y);
	vec3 room=vec3(.096,.051,.018)+floor_glow*vec3(.134,.067,.026);
	room+=tint*light*(.92+.48*upper);
	room+=vec3(.082,.074,.051)*smoothstep(.32,.91,r.y);
	float sun=max(0.,dot(r,normalize(SUN)));
	float bounce=max(0.,dot(r,normalize(vec3(.74,.38,-.57))));
	float blur=clamp(spread*1.22,.0,.92);
	float sparkle=pow(sun,mix(93.,19.,blur))*(1.-.76*blur);
	float lobe=.42*pow(sun,9.)+sparkle*.68;
	room+=mix(vec3(1.,.847,.534),vec3(1.,.96,.85),sparkle)*lobe*(1.-.59*sunset);
	room+=vec3(.366,.257,.159)*pow(bounce,14.);
	room=mix(room,vec3(.726,.426,.173),integrate*.41);
	// The same opening above the altar lights the skin and the
	// metalwork. A narrow image of the flame moves in the lower
	// hemisphere as a pendant or an earring turns.
	if (wedding_fire || chased) {
		vec3 window=normalize(vec3(.31,.633,.713));
		float aperture=clamp(dot(r,window),.0,1.);
		vec3 sheen=pow(aperture,mix(29.,9.,blur))*vec3(.406,.34,.259);
		float line=pow(1.-nv,3.)*smoothstep(-.38,.69,r.y);
		sheen+=vec3(.218,.185,.151)*line;
		if (wedding_fire){
			vec3 flame=vec3(.045*sin(4.11*TIME),.831,-1.25)-position;
			float facing=max(.0,dot(r,normalize(flame)));
			float sharp=pow(facing,mix(96.,18.,blur));
			float fire=(.73*sharp+.33*pow(facing,9.))*flutter(TIME);
			sheen+=vec3(1.37,.814,.341)*fire/(.61+.714*dot(flame,flame));
		}
		room+=sheen*(1.-.62*integrate);
	}
	if (chased) {
		room*=chasing(UV)*(.174+.826*COLOR.r);
		room*=vec3(1.089,1.133,1.118);
	}
	if (set_stones) {
		// Small cabochons have a coloured body below the moving reflected
		// surface. The pale beads scatter light across a broader area.
		float gem=floor(.36-UV.y);
		float diffuse=clamp(.62+.43*dot(n,normalize(SUN)),.17,1.);
		float daylight=1.-.62*sunset;
		float glint=(.76*sparkle+.39*pow(bounce,26.))*daylight;
		vec3 stone=gem<1.5?vec3(.635,.041,.071):vec3(.028,.385,.273);
		vec3 band=stone*(.39+.53*diffuse+.73*pow(1.-nv,2.));
		band+=vec3(.257,.241,.202)*light+vec3(.91,.936,.817)*glint;
		band+=stone*.281*smoothstep(.34,.89,-r.y);
		vec3 nacre=mix(vec3(.66,.484,.397),vec3(.991,.91,.763),diffuse);
		nacre*=.65+.39*diffuse;
		nacre+=.149*world+.105*vec3(.79,.924,.999)*pow(1.-nv,2.);
		nacre+=vec3(1.,.96,.87)*glint*.42;
		room=mix(room,mix(band,nacre,step(2.5,gem)),step(.5,gem));
		if(plait_flowers && gem<3.5){
			// The pearl collar and hammered gold surround the darker
			// stones. A broad reflection survives across a small setting.
			float fold=pow(max(0.,dot(r,normalize(vec3(-.39,.41,.82)))),mix(41.,7.,blur));
			float gold=1.-step(.5,gem);
			float translucent=step(.5,gem)*(1.-step(2.5,gem));
			vec3 metal=mix(room,vec3(.92,.612,.201),integrate*.29);
			metal+=vec3(.096,.082,.041)*(.4+.6*diffuse);
			room=mix(room,metal,gold);
			room+=translucent*stone*(.112+.25*max(0.,-r.y));
			room+=vec3(1.,.886,.72)*fold*mix(.46,.12,integrate);
		}
		if(plait_flowers && gem>3.5){
			vec3 ivory=vec3(.991,.95,.821)*(.62+.41*diffuse);
			vec3 calyx=vec3(.085,.254,.116)*(.57+.43*diffuse);
			vec3 rose=mix(vec3(.437,.034,.068),vec3(.942,.243,.293),diffuse);
			room=mix(mix(ivory,calyx,step(4.5,gem)),rose,step(5.5,gem))+.061*light;
            if(janaki_metal){
                // The roots of the petals can shelter one another even when
                // the entire braid is on the sunlit side of the head.
                float openness=clamp(COLOR.g,.0,1.);
                float tip=smoothstep(.0,.88,(.12235+UV.y+gem)/.054);
                float day=clamp(.377+.63*dot(n,normalize(eye-.456*INV_VIEW_MATRIX[0].xyz+.659*INV_VIEW_MATRIX[1].xyz)),0.,1.);
                float glancing=pow(1.-nv,2.);
                float fold=.712+.288*day;
                if(gem>5.5){
                    vec3 madder=mix(vec3(.354,.011,.042),vec3(.996,.187,.232),tip*fold);
                    float thread=sin(51.23*UV.x+.92*tip);
                    float edge_glow=glancing*smoothstep(.21,.997,tip);
                    room=madder*(.621+.41*day)*(.93+.14*openness);
                    room+=vec3(.331,.116,.093)*edge_glow+.031*thread*tip;
                }else if(gem<4.5){
                    room*=.81+.19*tip;
                    room+=vec3(.11,.073,.045)*day;
                }
                room*=vec3(.409,.311,.271)+vec3(.612,.708,.735)*openness;
            }
		}
		if(janaki_metal && gem<3.5){
            vec3 frame_x=INV_VIEW_MATRIX[0].xyz;
            vec3 frame_y=INV_VIEW_MATRIX[1].xyz;
            vec3 window_dir=normalize(eye-frame_x*.67+frame_y*.81);
            float soft_lobe=max(.0,dot(r,window_dir));
            float key=pow(soft_lobe,mix(41.,7.,integrate));
            float sky=clamp(dot(n,window_dir)*.5+.5,.0,1.);
            float rim=pow(1.-nv,2.5);
            float veil_reflection=smoothstep(-.12,.39,-r.y);
            float pearl_atmosphere=smoothstep(.05,.89,nv);
            float amber=clamp(.43+.31*dot(r,frame_x)+.57*dot(r,frame_y),.0,1.);
            float glint_line=smoothstep(.0,.25,r.y)*(1.-smoothstep(.25,.58,r.y));
            if(gem>2.5){
                // Pearl body colour, warm internal bounce, slight cool edge and reflected key.
                vec3 milk=mix(vec3(.406,.303,.243),vec3(.972,.943,.914),sky*sky);
                milk=mix(milk,vec3(.683,.619,.547),rim*.68);
                milk+=vec3(.084,.086,.11)*pow(soft_lobe,6.);
                milk+=vec3(.154,.032,.006)*veil_reflection*(1.-pearl_atmosphere);
                room=mix(room,milk,.86)+vec3(.56,.531,.51)*key;
            }else if(gem>.5) {
                // A polished face over colour returned from the pavillion facets.
                vec3 mineral=gem<1.5?vec3(.716,.024,.126):vec3(.029,.458,.365);
                float facet=.28+.532*sky+.43*max(.0,-r.y)+.31*rim;
                vec3 body=mineral*facet+vec3(.067,.022,.007)*upper;
                body+=vec3(.94,.878,.846)*key*.74+world*.064;
                body+=mineral*.23*glint_line;
                room=mix(room,body,.857);
            }else{
                vec3 alloy=mix(vec3(.288,.107,.049),vec3(1.015,.784,.413),amber);
                alloy+=vec3(.336,.231,.106)*glint_line+vec3(.674,.639,.534)*key;
                float gleam=pow(max(0.,dot(r,normalize(eye+frame_x*.82+frame_y*.271))),mix(41.,8.,integrate));
                vec3 warm_edge=vec3(.86,.533,.237)*gleam;
                room=mix(room,alloy,.686)*vec3(1.,.978,.936)+warm_edge*.64;
            }
            room*=.846+.173*max(.0,dot(n,window_dir));
            // Neighbouring beads and recessed stones occlude the broad
            // reflection. The hottest part of the window still resolves.
            float seating=clamp(1.-COLOR.g,.0,1.);
            room*=vec3(1.)-vec3(.502,.584,.64)*seating*(1.-.371*key);
            vec3 point_spark=vec3(.382,.291,.187)*pow(soft_lobe,89.)*(1.-seating);
            room+=point_spark*(1.-.75*integrate);
        }
        room*=.18+.82*COLOR.r;
	}
	if(ceremony_item>0) {
        vec3 frame_right=INV_VIEW_MATRIX[0].xyz;
        vec3 frame_up=INV_VIEW_MATRIX[1].xyz;
        vec3 source=normalize(eye-.56*frame_right+.858*frame_up);
        float key_cos=clamp(dot(n,source),.0,1.);
        float pale=clamp(dot(r,source),.0,1.);
        float sharp=pow(pale,mix(45.,9.,integrate));
        float sheen=pow(pale,7.);
        float rim=pow(1.-nv,2.);
        if(ceremony_item==1){
            // Polished emerald. The lower facets return light through the
            // interior, leaving the upper edge dark against the gold bezel.
            vec2 q=vec2(sin(6.283185*UV.x)*sin(3.141593*UV.y),-cos(3.141593*UV.y));
            float radius=length(q);
            float angle=atan(q.y,q.x);
            float radial=.5+.5*cos(10.*angle+.44*radius);
            float side=1.-smoothstep(.72,.996,radius);
            vec3 inside=mix(vec3(.02,.188,.129),vec3(.019,.515,.375),smoothstep(.67,1.68,1.-q.y));
            float facets=mix(.775,1.118,radial)*(.517+.483*side);
            float lower=pow(max(.0,-q.y),1.5);
            vec3 crystal=inside*(.35+.81*facets)+vec3(.014,.118,.086)*lower;
            vec2 window_edge=q-vec2(-.297,.551)+.162*vec2(dot(r,frame_right),dot(r,frame_up));
            window_edge.y+=window_edge.x*.27;
            vec2 aperture=abs(window_edge)-vec2(.192,.107);
            float crown=1.-smoothstep(.0,.148+fwidth(radius),length(max(aperture,vec2(.0))));
            crystal+=vec3(.314,.398,.341)*crown;
            crystal+=vec3(.193,.345,.338)*exp(-dot(q-vec2(.4,-.40),q-vec2(.4,-.40))*16.);
            room=crystal+vec3(.52,.582,.544)*sharp+.046*world;
        }else if(ceremony_item==2){
            float broad=clamp(dot(r,frame_up)*.5+.51,.0,1.);
            vec3 gilt=mix(vec3(.49,.186,.057),vec3(.961,.688,.319),broad);
            room=mix(room,gilt,.526)+vec3(.436,.353,.254)*sharp+vec3(.184,.106,.038)*sheen;
        }else if(ceremony_item==3){
            room=mix(vec3(.304,.205,.164),vec3(.949,.905,.839),.193+.823*pow(key_cos,1.49));
            room=mix(room,vec3(.682,.579,.507),rim*.71);
            room+=vec3(.47,.445,.413)*sharp+vec3(.141,.132,.127)*sheen+.083*world;
        }else{
            room=mix(vec3(.274,.028,.037),vec3(.755,.051,.044),.09+.91*key_cos);
            room+=vec3(.37,.304,.248)*sharp+vec3(.147,.084,.046)*sheen+.064*world+.106*rim*vec3(1.,.42,.29);
        }
    }
    ALBEDO=fire_response*room;
    if(janaki_metal){
        vec3 jewelLight=vec3(1.036,1.002,.949);
        ALBEDO*=jewelLight;
        vec3 front18=normalize(eye-.644*INV_VIEW_MATRIX[0].xyz+.988*INV_VIEW_MATRIX[1].xyz);
        float polish18=pow(clamp(dot(r,front18),0.,1.),26.);
        ALBEDO+=vec3(.582,.478,.351)*polish18*(.39+.61*COLOR.r);
        // Recess the foil seats below the lustre of the small pearls.
        float kun25=1.-smoothstep(.002,.009,abs(COLOR.b-.68));
        ALBEDO*=mix(vec3(1.),vec3(.99,.978,.959),kun25);
        vec3 hot=max(vec3(.0),ALBEDO-.845);
        ALBEDO-=hot-hot/(1.+hot*3.18);
    }
}
