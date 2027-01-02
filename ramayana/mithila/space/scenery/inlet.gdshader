shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

#include "res://mithila/space/scenery/sea.gdshaderinc"
#include "res://mithila/space/promise/river_view.gdshaderinc"

// During Sampati's offering this is the existing simulation clock for
// marking the sand. Outside that activity the breakers move freely.
uniform float beach_wave = -1.;
// Two mainland events share the same water and bank reflection. Both
// controls return to -1 on a cut or restart, leaving the tide running.
uniform float salt_wave = -1.;
uniform float ocean_rise = -1.;
varying vec3 position_world;
varying vec3 slope;
varying float high;
varying float distance_in;

void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float side=max(.0,abs(p.x)-54.);
	p.x+=sign(p.x)*side*side*.572;
	float d=max(.0,p.z-41.98);
	float u=d/156.04;
	d*=.204+.796*u*u;
	d+=244.*pow(smoothstep(.734,1.,u),2.);
	float along=sin(.652*p.x+clock*.47)+.661*cos(1.079*p.x+.3);
	float front=42.63+.206*along+.489*sin(clock*1.146+.206*p.x);
	if(beach_wave>=.0) {
		float margin=smoothstep(-36.,-33.7,p.x)*(1.-smoothstep(-15.,-13.,p.x));
		front=mix(front,43.518-1.847*beach_wave+.107*cos(p.x*4.7),margin);
	}
	if(salt_wave>=.0) {
		float margin=1.-smoothstep(4.1,11.3,abs(p.x+16.));
		front=mix(front,40.759-1.241*salt_wave+.085*along,margin);
	}
	p.z=41.98+d+(front-41.98)*exp(-.187*d);
	distance_in=p.z-front;
	vec3 gradient;
	high=tide_at(p.xz,gradient);
	float open=smoothstep(44.4,50.8,p.z);
	float shallow=-.004-.01*max(.0,p.z-42.);
	float lip=.071*smoothstep(.0,.61,distance_in);
	p.y=mix(shallow+lip,-.18,smoothstep(44.,47.,p.z));
	p.y+=high*open*.821*(1.-smoothstep(39.,71.,d));
	slope=mix(vec3(.0,1.,.0),gradient,.21+.67*open);
	if(salt_wave>=.0) {
		// An advancing curl lifts to the lip of Lakshmana's bowl.
		float depth=distance_in-.713;
		float front_strength=1.-smoothstep(4.7,9.7,abs(p.x+16.));
		float curl=.319*front_strength*smoothstep(.067,.571,salt_wave);
		p.y+=curl*(1.-smoothstep(.0,.862,abs(depth)));
		slope.z+=curl*depth*3.1*(1.-smoothstep(.314,.917,abs(depth)));
	}
	if(ocean_rise>=.0) {
		vec2 r=p.xz-vec2(-16.,43.713);
		float l=length(r);
		float lift=(1.-smoothstep(.641,4.79,l))*smoothstep(.04,.62,distance_in);
		float pulse=sin(5.34*l-6.61*ocean_rise);
		p.y+=lift*(.129+.133*pulse);
		slope.xz-=lift*r*.413*cos(5.34*l-6.61*ocean_rise);
	}
	VERTEX+=p-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	position_world=p;
}

void fragment(){
	vec2 p=position_world.xz;
	vec3 sight=CAMERA_POSITION_WORLD-position_world;
	vec3 water=water_surface(p,sight,slope,high,p);
	vec3 horizon=mix(vec3(.424,.608,.671),vec3(.246,.272,.399),evening);
	water=mix(water,horizon,smoothstep(39.,117.,length(sight)));
	water=mix(water,mix(vec3(.726,.774,.809),vec3(.547,.483,.518),evening),smoothstep(104.,337.,length(sight)));
	// Local breakers trace the base of the sea arch and the skerries.
	vec2 a=p-vec2(-41.3,65.48);
	vec2 q=vec2(dot(a,vec2(.949,.315)),dot(a,vec2(-.315,.949)));
	float toe=length(vec2(abs(q.x)-6.06,q.y)) - 2.76;
	toe=min(toe,length((p-vec2(-7.71,54.8))*vec2(.771,1.)) - 3.27);
	toe=min(toe,length((p-vec2(-35.46,47.39))*vec2(.748,1.)) - 1.75);
	// The close reefs on both sides of the vault are common to all
	// watches. Keep the separate spit at the water offering undisturbed.
	toe=min(toe,length((p-vec2(-42.87,43.14))*vec2(.846,1.)) - 1.207);
	toe=min(toe,length((p-vec2(-54.21,49.48))*vec2(.814,1.)) - 2.341);
	toe=min(toe,length((p-vec2(11.31,62.63))*vec2(1.,.803)) - 4.861);
	toe=min(toe,length((p-vec2(25.12,49.654))*vec2(1.,.797)) - 2.414);
	float sand=1.-smoothstep(.21,4.41,min(toe,distance_in));
	vec2 drift=vec2(.041,-.206)*clock;
	float foam=texture(foam_map,p*vec2(.297,.664)+drift).g-.424;
	float grain=texture(foam_map,p*vec2(.838,1.571)-drift*.312).g-.413;
	float surf=sin(p.x*4.768+clock*.742)+.56*cos(p.x*1.794-clock*.72);
	float front=distance_in+foam*.971+.116*surf;
	if(distance_in<.18 && front<-.013)discard;
	float wave=1.-smoothstep(.059,.494,abs(front-.21));
	float rim=1.-smoothstep(.14,1.241,abs(toe+foam*1.73+.53*high));
	float lace=smoothstep(-.084,.132,foam+.679*grain+.096*high);
	float band=smoothstep(.65,.96,sin(front*4.571+clock*2.16+foam*14.56+grain*7.416));
	float froth=(.493+.487*lace)*max(wave,rim)+sand*(.214*band+.24*lace);
	// The first incoming swell is darker behind each rock. A second
	// broken white line then peels away across the shallower shelf.
	float ebb=toe+.713*high+2.411*foam+.863*grain;
	float wrap=clamp(1.-abs(ebb-1.421)*1.618,.0,1.);
	float shell=1.-smoothstep(-.4,1.056,ebb);
	froth+=wrap*lace*(.44+.37*high);
	water*=mix(vec3(1.),vec3(.271,.522,.543),shell);
	water+=vec3(.049,.081,.069)*wrap;
	if(salt_wave>=.0) {
		float crest=1.-smoothstep(.04,.321,abs(front-.713));
		froth+=crest*smoothstep(.0,.64,salt_wave)*(.267+.537*lace);
	}
	if(ocean_rise>=.0) {
		// Break the returning rings where they run into the irregular
		// beach. A band of luminous spray clings to the centre on entry.
		float radius=length(p-vec2(-16.,43.713));
		float arc=5.34*radius-6.61*ocean_rise+foam*3.41+grain*1.863;
		float reach=1.-smoothstep(.641,4.79,radius);
		float churn=smoothstep(.277,.969,sin(arc))*(.237+.621*lace);
		froth+=reach*(churn+.413*lace*(1.-smoothstep(.31,1.517,ocean_rise)));
	}
	vec3 turquoise=mix(vec3(.163,.524,.493),vec3(.07,.182,.263),evening);
	water=mix(water,turquoise,.537*sand);
	vec2 distortion=.226*slope.xz+vec2(foam,grain)*.46;
	water=bank_reflection(water,position_world,distortion,.51);
	water*=1.-.154*smoothstep(.58,.92,water.g);
	vec3 white=mix(vec3(.913,.96,.88),vec3(.531,.568,.689),evening);
	ALBEDO=mix(water,white,min(.986,froth));
}
