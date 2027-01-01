shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying vec3 land;
varying vec3 world_point;
varying vec3 slope;
uniform sampler2D stone : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D bluffshade : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform bool local_court = false;
uniform float dusk = 0.;
uniform bool district = false;
uniform bool snow = false;
uniform bool coast = false;

void vertex() {
	// Terrain can move as a single unit for the battlefield cutaway. Keep
	// the snow line, material and erosion attached to its actual contours.
	land = VERTEX;
	world_point = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	slope = MODEL_NORMAL_MATRIX * NORMAL;
}

#include "res://mithila/space/promise/greystone.gdshaderinc"

void fragment() {
	vec3 delta = world_point - CAMERA_POSITION_WORLD;
	float dist = length(delta);
	vec3 n = normalize(slope + vec3(.0,.0001,.0));
	// Blend the face plane and the smoothed slope. Steep gullies hold
	// their shape and the open pastures between them stay continuous.
	vec3 face = normalize(cross(dFdx(world_point),dFdy(world_point)));
	if(face.y<.0)face=-face;
	n=normalize(mix(n,face,.204+.146*(1.-n.y)));
	vec2 seam=vec2(land.x+.62*land.z,.71*land.y+.14*land.z-.13*land.x);
	vec2 plan=land.xz*.043+land.y*vec2(.011,-.013);
	float canopy=texture(stone,plan).g;
	float grain=texture(stone,seam*.119).g;
	float crest=texture(stone,seam*.026+plan*.18).r;
	float relief=strata_grain(seam*vec2(.152,.11));
	float debris=strata_grain(.381*land.xz+.137*land.y);
	canopy+=.266*(debris-.5)+.194*(relief-.5);
	grain+=.317*(relief-.5)+.173*(debris-.5);
	crest+=.291*(relief-.5);
	float fold=(.151*land.y+.026*land.z-.018*land.x+.62*crest+.17*grain);
	float strata=(1.-smoothstep(.037,.216,abs(fract(fold)-.5)))*(1.-smoothstep(.16,.74,fwidth(fold)));
	float crack=smoothstep(.22,.58,grain+.31*crest-.14);
	float steep=smoothstep(.17,.739,1.-n.y+.31*(grain-.45));
	float bare=smoothstep(6.,27.,land.y+14.*(canopy-.4));
	vec3 green=mix(vec3(.082,.156,.132),vec3(.337,.404,.201),smoothstep(.246,.631,canopy));
	vec3 sediment=mix(vec3(.162,.141,.137),vec3(.587,.501,.375),crack);
	sediment*=.941+.237*crest-.182*strata;
	vec3 base=mix(green,sediment,max(steep,.67*bare));
	if(snow) {
		// Wind exposes dark ridges above the tree line. Snow settles in
		// shelves and hollows instead of making a level white cap.
		vec2 shelf=vec2(.418*land.x-.693*land.z,.467*land.y+.096*land.x);
		float cut=strata_grain(land.xz*.127+land.y*vec2(-.023,.015));
		float vein=strata_grain(shelf*vec2(.271,.459)+.736*relief);
		float chip=strata_grain((seam-.417*shelf)*.892+.674*vein);
		float deposit=1.166*(grain-.438)+.417*(vein-.5)+.251*(chip-.5)+.327*(cut-.5);
		float ice=smoothstep(11.,32.,land.y+17.*deposit+7.1*(relief-.51));
		float snowfield=ice*smoothstep(.479,.796,.39*n.y+.139*face.y+
			.179*n.x+.184*ice+.167*vein+.073*cut+.866*deposit);
		vec3 moraine=mix(vec3(.098,.147,.189),vec3(.418,.433,.449),crack);
		vec3 glacier=mix(vec3(.477,.625,.721),vec3(.954,.979,.997),.38+.62*crack);
		float tundra=smoothstep(.34,.81,n.y+deposit*.341+.087*cut);
		vec3 rubble=greystone(stone,land,n,vec3(.467,.463,.443),.412,tundra);
		float debris_field=clamp(.157+steep*.718+.237*vein+.229*deposit,.0,.917);
		base=mix(base,rubble,debris_field);
		moraine*=clamp(.83-.146*strata+.783*deposit,.421,1.379);
		base=mix(base,moraine,bare);
		base=mix(base,glacier*(.91+.227*chip),snowfield);
		n=normalize(n+vec3(.472*deposit,.123*chip,.234*(vein-.5)));
	}
	if(coast) {
		float sand=1.-smoothstep(.3,2.7,land.y+canopy*.61);
		base=mix(base,vec3(.681,.545,.33),sand);
		base=mix(base,vec3(.104,.29,.316),1.-smoothstep(-.89,.03,land.y));
	}
	vec3 light=normalize(vec3(-.42,mix(.48,.189,dusk),.72));
	float sun=max(.0,dot(n,light));
	float glow=max(.0,dot(delta/max(dist,.001),light));
	float low=1.-smoothstep(.0,18.,land.y);
	vec3 skylight=vec3(.424,.527,.66)+vec3(.136,.154,.151)*n.y;
	vec3 bounced=mix(skylight,vec3(.212,.176,.29),dusk);
	base*=bounced+sun*mix(vec3(.643,.574,.412),vec3(.563,.246,.104),dusk);
	float contact=texture(bluffshade,.5+land.xz/(local_court ? 176. : coast ? 563.2 : 352.)).r;
	base*=1.-contact*vec3(.639,.612,.526);
	float haze=.069+.693*smoothstep(39.,district ? 327. : 286.,dist);
	if(snow)haze*=1.-.269*smoothstep(22.,83.,land.y);
	haze+=low*(.106+.144*smoothstep(38.,193.,dist));
	float mist=1.-smoothstep(4.,31.,land.y+8.*crest);
	vec3 air=mix(vec3(.514,.653,.763),vec3(.803,.778,.714),mist);
	air+=vec3(.163,.117,.035)*pow(glow,4.);
	vec3 evening=vec3(.224,.209,.321)+vec3(.571,.226,.046)*pow(glow,5.);
	ALBEDO=mix(base,mix(air,evening,dusk),min(haze,.866));
}
