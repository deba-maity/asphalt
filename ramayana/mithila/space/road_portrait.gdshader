shader_type spatial;
render_mode unshaded, cull_back;

#include "res://mithila/space/promise/lamplight.gdshaderinc"
#include "res://mithila/space/promise/reflection.gdshaderinc"

uniform bool chased = false;
uniform bool set_stones = false;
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
		vec3 stone=gem<1.5?jewel_tone:vec3(.53,.029,.054);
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
		}
		room*=.18+.82*COLOR.r;
	}
	ALBEDO=fire_response*room;
}
