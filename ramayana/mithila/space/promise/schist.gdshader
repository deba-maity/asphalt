shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

#include "res://mithila/space/promise/ford_shadow.gdshaderinc"
uniform sampler2D stone : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D ground : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cover_map : filter_linear_mipmap, repeat_disable;
uniform float stream_height = -.18;
uniform bool channel = true;
uniform float sunset = 0.;
uniform bool forest_beds = false;
varying vec3 world;
varying vec3 norm;

// A single projection streaks along the sides of tilted shelves. Keep
// the fine grain at the same physical scale across all three planes.
vec3 rock_grain(vec3 p, vec3 n) {
	vec3 balance=n*n;
	balance*=balance;
	balance/=max(dot(balance,vec3(1.)),.001);
	vec3 lateral=texture(stone,p.zy).rgb;
	vec3 top=texture(stone,p.xz).rgb;
	vec3 front=texture(stone,p.xy).rgb;
	return lateral*balance.x+top*balance.y+front*balance.z;
}

// Follow the long bedding planes across a group of boulders. A pair of
// oblique fractures breaks the edge at intervals of a few metres. Use
// metre-scale grain here so a distant bank survives the texture mipmaps.
vec3 ledges(vec3 clay, vec3 n, vec3 p, float lift, float damp){
	vec2 beds=vec2(dot(p.xz,vec2(.71,-.73)),dot(p.xz,vec2(.68,.62)));
	vec2 band=vec2(beds.x+.47*p.y,beds.y-.76*p.y);
	vec3 seams=texture(ground,.047*band,.78).rgb;
	vec3 earth=texture(stone,vec2(.16*beds.x-.052*beds.y,.103*beds.y+.073*p.y),.61).rgb;
	float relief=clamp((seams.r-.633)*8.79,-.51,.53);
	float flint=clamp((earth.b-.43)*6.33,-.46,.48);
	float lode=1.741*p.y-.141*beds.x+.208*beds.y;
	lode+=.178*sin(.728*beds.y+.596*beds.x)+.46*relief+.163*flint;
	float face=1.-smoothstep(.45,.93,abs(n.y));
	float seam=abs(fract(lode)-.5);
	float slope=length(vec2(dFdx(lode),dFdy(lode)));
	float cut=1.-smoothstep(.012,.083+.36*slope,seam);
	float chip=1.-smoothstep(.025,.131+.19*slope,abs(fract(lode-.156)-.5));
	vec2 split=vec2(.682*beds.x+.44*beds.y+.135*p.y,.411*beds.x-.408*beds.y-.311*p.y);
	split+=.21*relief+.085*flint;
	vec2 gaps=1.-smoothstep(vec2(.002),vec2(.033,.021)+fwidth(split)*.39,abs(fract(split)-.5));
	float line=clamp(.66*cut+.71*gaps.x+.69*gaps.y,.0,1.);
	float clear=1.-smoothstep(.26,.74,slope);
	float dark=line*clear*face;
	float glint=chip*clear*face;
	clay*=1.+.51*relief+.304*flint-.367*dark+.17*glint;
	vec3 iron=vec3(.41,.262,.156);
	clay=mix(clay,iron,.27*smoothstep(.11,.48,relief-.47*flint));
	// Moss grows on the broken upward planes, with a few darker
	// drips down the face below them. Retain the wet band at water level.
	float sheltered=smoothstep(-.21,.94,n.y+.9*relief-.36*flint);
	float colony=smoothstep(-.05,.49,relief-1.21*flint+.21*n.y);
	vec3 lichen=mix(vec3(.194,.224,.118),vec3(.438,.477,.251),sheltered);
	float growth=clamp(.217*sheltered+.76*colony,.0,.863);
	clay=mix(clay,lichen*(.89+relief*.73-.18*dark),growth*sheltered*lift*(1.-damp));
	return clay;
}

void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	norm=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	projected=project_shadow(world);
}

void fragment(){
	vec3 n=normalize(norm);
	vec3 light=normalize(vec3(-.364,.743,.561));
	vec3 eye=normalize(CAMERA_POSITION_WORLD-world);
	float ao=texture(cover_map,world.xz/192.+.5).r;
	vec2 xz=world.xz+world.y*vec2(.583,-.715);
	vec3 rock;
	if(forest_beds)rock=rock_grain(.674*world,n);
	else rock=texture(stone,.87*xz).rgb;
	vec2 bank_grain=vec2(.35*xz.x-.39*xz.y,1.3*world.y+.16*xz.x+.21*xz.y);
	vec3 patina=texture(ground,forest_beds?vec2(.339*world.x-.436*world.z,.412*world.y+.239*world.x+.351*world.z):bank_grain).rgb;
	float height=channel?(abs(world.z+7.)<15.?stream_height:-.18):-.4;
	float rise=world.y-height;
	float damp=1.-smoothstep(.038,.256,rise+.292*(patina.r-.63));
	float dapple=patina.g-.434;
	float moss=smoothstep(.342,.541,patina.g+rock.b-.436)*(.39+.54*max(.0,n.y));
	vec3 fine=texture(ground,xz*vec2(1.483,2.073)+.42*world.y).rgb;
	if(forest_beds){
		fine=mix(fine,vec3(.44),.644);
		moss*=.46+.254*max(.0,n.y);
	}
	float strata=patina.r-.63+1.36*(fine.g-.44);
	float layers=world.y*5.2-dot(world.xz,vec2(.578,.41))+6.25*dapple+1.22*strata;
	float marks=1.-smoothstep(.005,.067,abs(fract(layers)-.5));
	marks*=1.-smoothstep(.064,.276,fwidth(layers));
	vec3 clay=rock*(.806+1.36*dapple+1.01*strata-.127*marks);
	clay=mix(clay,vec3(.275,.293,.116)*(1.+1.55*dapple),moss);
	clay*=mix(vec3(1.),vec3(.461,.518,.551),damp);
	float shine=pow(max(.0,dot(normalize(light+eye),n)),14.);
	float rim=pow(1.-clamp(dot(eye,n),0.,1.),3.);
	vec3 daylight=mix(vec3(.54,.65,.78),vec3(1.15,1.13,1.07),smoothstep(-.462,.924,dot(light,n)));
	// Each fissure keeps its own occlusion and iron oxide tint. The
	// broken surfaces pick up warm light on the upper exposed ledges.
	float grain=dot(rock,vec3(.21,.68,.11));
	float upper=smoothstep(.041,.626,rise);
	float cut=COLOR.b;
	float crevice=COLOR.g;
	vec3 quartz=mix(vec3(1.094,.894,.692),vec3(.784,.777,.801),smoothstep(.354,.659,grain));
	vec3 seam=mix(quartz,vec3(.539,.392,.327),.63*cut);
	clay*=mix(vec3(1.),seam,.89*upper);
	clay*=.76+.23*crevice+.21*(fine.g-.47);
	clay*=1.-.233*cut;
	clay=ledges(clay,n,world,upper,damp);
	if(forest_beds) {
		// Keep lichen in damp cracks, with bare weathered stone at
		// the lip. The deep stratum changes over several rock faces.
		float ledge=smoothstep(.388,.927,n.y);
		float oxide=smoothstep(.349,.588,.52*patina.g+.48*rock.g);
		vec3 tone=mix(vec3(.678,.732,.716),vec3(.714,.634,.557),oxide);
		vec3 stratum=rock*tone*(.74+.33*crevice-.21*cut);
		clay=mix(clay,stratum,(.641-.224*ledge)*(1.-damp));
	}
	float body=.61+.57*smoothstep(-.057,.594,world.y);
	float self=clamp((crevice-.7)*.85+.79,.35,1.);
	vec3 colour=clay*daylight*self*body*mix(.76,1.14,COLOR.r);
	colour+=vec3(.613,.817,.821)*(.077+.29*damp)*(shine+.5*rim);
	colour*=mix(vec3(1.),vec3(.653,.716,.858),ao);
	colour*=mix(vec3(1.),vec3(.67,.627,.74),sunset);
	ALBEDO=mix(colour*crossing_light(),mix(vec3(.56,.653,.684),vec3(.218,.23,.363),sunset),.563*smoothstep(17.,81.,distance(CAMERA_POSITION_WORLD,world)));
}
