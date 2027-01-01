shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://mithila/space/scenery/sea.gdshaderinc"
#include "res://mithila/space/scenery/flight_light.gdshaderinc"

// The travelling court flies over a channel, sheltered coves and finally
// the navigable river. Keep the open sea shading at the far horizon.
uniform int reach = 0;
uniform sampler2D current : filter_linear_mipmap, repeat_enable;
uniform vec3 pavilion = vec3(0., 0., 0.);
varying vec2 at;
varying vec3 sight;
varying vec2 flow;
varying vec2 drift;
varying vec3 slope;
varying float crest;
varying float shoal;

// The bend and half width of the Ganga follow home_delta.TURNS. Evaluate
// at vertices, so the first shoal also bends behind the starting camera.
vec2 ganga(float z){
	vec2 p=vec2(-14.,8.74);
	p+=vec2(12.37,1.73)*smoothstep(-46.,-28.,z);
	p+=vec2(-2.34,-.857)*smoothstep(-28.,-22.,z);
	p+=vec2(7.08,.461)*smoothstep(-22.,-14.,z);
	p+=vec2(.72,-.427)*smoothstep(-14.,-6.,z);
	p+=vec2(-6.441,-1.287)*smoothstep(-6.,.66,z);
	p+=vec2(-1.98,.837)*smoothstep(.66,8.,z);
	p+=vec2(7.057,.586)*smoothstep(8.,16.,z);
	p+=vec2(.683,-1.146)*smoothstep(16.,24.,z);
	p+=vec2(-5.865,.543)*smoothstep(24.,32.,z);
	return p+vec2(4.886,-.31)*smoothstep(32.,44.,z);
}

void vertex(){
	at=VERTEX.xz;
	flow=at-vec2(0.,distance_run);
	drift=flow;
	float cover=smoothstep(42.,64.,length(at));
	float noise=textureLod(foam_map,at*vec2(.013,.026),.81).g-.437;
	float shoals=.0;
	if(reach==0){
		float head=length((vec2(abs(at.x),at.y)-vec2(21.,-10.36))*vec2(.962,1.));
		float bridge=max(abs(at.x)-15.,abs(at.y+6.42+3.59*smoothstep(.0,16.,abs(at.x)))-1.53);
		float shore=max(18.7+2.77*sin(.194*at.y)-abs(at.x),abs(at.y+9.)-19.);
		shoals=1.-smoothstep(-.768,5.43,min(min(head-10.,bridge*1.723),shore)+15.7*noise);
	}else if(reach==1){
		float sand=length(at*vec2(1.03,.891))-10.463;
		float forest=18.71-abs(at.x)+2.71*sin(at.y*.24);
		shoals=1.-smoothstep(-.811,3.742,min(sand,forest)+14.1*noise);
	}else if(reach==2){
		vec2 bend=ganga(at.y);
		drift.x-=.719*bend.x;
		float left=bend.y-abs(at.x-bend.x);
		shoals=1.-smoothstep(-.714,3.521,min(left,32.9+at.y)+8.3*noise);
	}else if(reach==3){
		float edge=-2.416+2.61*cos(.218*at.x)+.721*sin(.764*at.x);
		float inlet=at.y-edge+11.3*noise;
		shoals=1.-smoothstep(.17,4.83,abs(inlet));
	}else if(reach==4){
		float bend=8.5+1.23*cos(.2*at.x)+.364*at.x+1.351*sin(.31*at.x);
		drift=vec2(at.y-bend,at.x);
		float edge=3.977-abs(at.y-bend);
		shoals=1.-smoothstep(-.337,2.133,edge+6.8*noise);
	}
	if(mapped){
		vec2 uv=at/96.+vec2(.5);
		float mask=1.-smoothstep(43.,47.7,max(abs(at.x),abs(at.y)));
		float floor_level=textureLod(banks,uv,1.97).b;
		shoals=mix(shoals,floor_level,mask);
	}
	shoal=shoals*(1.-cover);
	vec2 p=flow+(1.-cover)*vec2(
		2.28*sin(.226*at.y-.115*at.x-.177*clock)+17.2*noise,
		1.98*cos(.142*at.x+.137*at.y+.184*clock)-8.83*noise);
	vec3 geom;
	float base=tide_at(p,geom);
	float scale=mix((reach==0?.46:.178)*(1.-.522*shoal),1.,cover);
	crest=scale*base;
	slope=mix(vec3(.0,1.,.0),geom,scale);
	VERTEX.y+=crest;
	sight=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
	vec3 water=water_surface(at,sight,slope,crest,flow);
	float span=max(length(at),length(sight)*.81);
	float distance_fade=1.-smoothstep(43.,71.,span);
	vec2 breeze=vec2(.011,-.086)*clock;
	bool river=reach==2||reach==4;
	float course=texture(foam_map,drift*vec2(.039,.103)+breeze*.317).g-.437;
	float stir=texture(foam_map,drift*vec2(.197,.379)-breeze+course*.337).g-.437;
	vec2 waves=texture(current,drift*vec2(.107,.224)+breeze*.31+course*.343).rg-.5;
	vec2 wake=texture(current,drift.yx*vec2(.083,.144)-breeze.yx*.827+waves*.077).rg-.5;
	vec2 bank=waves+vec2(wake.y,-wake.x)*.671;
	if(reach==4)bank=bank.yx;
	vec3 refresh=normalize(slope+vec3(stir+bank.x,.0,-course+bank.y)*1.147);
	vec3 view=normalize(sight);
	vec3 halfway=normalize(view+vec3(-.437,.749,-.692));
	float light=pow(clamp(dot(refresh,halfway),.0,1.),86.);
	vec3 fleck=vec3(1.,.836,.594);
	// Sample the bed through the waves. Do this in world space, while the
	// current texture changes its direction at each bend in the channel.
	vec2 ripple=bank*.417+vec2(.371*crest+stir,.941*course-.316*crest);
	vec3 basin=vec3(.0,.0,shoal);
	if(mapped)basin=site(at+ripple);
	float edge=smoothstep(.031,.792,basin.b+.611*course+.387*stir-.258*crest);
	float shelf=smoothstep(.162,1.,basin.b+.147*crest);
	float field=.963+1.537*course+.923*stir+.336*crest+.572*waves.y;
	vec3 tint=reach==0?vec3(.041,.354,.417):vec3(.053,.304,.286);
	vec3 sand=river?vec3(.371,.528,.329):vec3(.127,.584,.493);
	tint=mix(tint,sand,edge*.78);
	vec3 lit=tint*field*mix(vec3(1.),vec3(.587,.673,.893),evening);
	float sky=pow(1.-clamp(dot(refresh,view),.0,1.),1.741);
	lit=mix(lit,mix(vec3(.776,.839,.816),vec3(.473,.427,.546),evening),sky*.627);
	lit+=fleck*light*(.631-.294*edge);
	// Carry the flyer's moving shadow through shallow water and over the
	// water under the wooden bridge. Do not double shade the open ocean.
	vec2 delta=(at-shade.xy)/vec2(1.21,2.19);
	lit*=1.-.67*shade.z*(1.-smoothstep(.26,1.02,length(delta)));
	water=mix(water,lit,(reach==0?.374:.771)*distance_fade);
	vec3 ribbon=mix(vec3(.761,.911,.869),vec3(.322,.564,.573),evening);
	float surge=basin.b-.731+.914*course+.76*stir-.417*crest+.279*waves.x;
	float swash=abs(surge+.081*sin(3.91*drift.y+clock*2.72+3.816*waves.y));
	float rim=1.-smoothstep(.023,.207,swash);
	float bubbles=smoothstep(-.137,.123,stir+1.218*course+waves.x);
	float foam=(.141+.612*bubbles)*rim+.176*shelf*bubbles;
	water=mix(water,ribbon,(reach==0?.921:(river?.278:.436))*foam*distance_fade);
	if(mapped){
		// A short reflection of the dark bank changes with the camera and
		// breaks into small facets at the base of each stair and piling.
		vec2 reflected=at+1.833*ripple-view.xz*mix(.866,2.117,sky);
		vec3 strip=site(reflected);
		float canopy=strip.g*.526+strip.b*.346;
		vec3 green=vec3(.037,.114,.087)+tint*.289;
		water=mix(water,green,canopy*(.216+.477*sky));
		water*=daylight(basin.rg);
	}
	vec2 p=at-pavilion.xy;
	float shadow=1.-smoothstep(.188,1.96,length(max(abs(p)-vec2(3.41,4.266),vec2(.0))));
	water*=1.-.48*shadow*pavilion.z;
	ALBEDO=water;
}
