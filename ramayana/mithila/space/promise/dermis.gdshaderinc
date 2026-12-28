// World-space lighting shared by the moving portrait and the skinned body.
// The compatibility renderer presents unshaded colours in display space.
// Integrate the diffuse and oily layers in approximate linear light.
#include "res://mithila/space/promise/lamplight.gdshaderinc"
#include "res://mithila/space/promise/occluders.gdshaderinc"
varying vec2 illumination;
const vec3 DAY_KEY = vec3(-.45314, .70926, .54179);
const vec3 SKY_EDGE = vec3(.699, .442, -.562);
uniform vec3 neck_tone = vec3(.0);
uniform sampler2D pores : filter_linear_mipmap_anisotropic, repeat_enable;

uniform mat4 throat_frame=mat4(1.);
uniform bool neck_definition=false;
float sat(float a) { return clamp(a,0.,1.); }


// Use the two moving head markers to estimate the loss of skylight under
// the chin. Apply the same world-space falloff on both sides of the joint.
// In a profile the far side of the neck stays open to the sky.
float throat_light(vec3 p,vec3 n){
	vec4 jaw=occluders[1];
	vec3 below=jaw.xyz-p;
	float r=max(.0001,jaw.w);
	float d=dot(below,below);
	float distance2=d/(r*r);
	float under=smoothstep(.18,1.27,below.y/r);
	float facing=smoothstep(-.42,.31,dot(n,below)*inversesqrt(max(.000001,d)));
	return 1.-.318*under*facing*(1.-smoothstep(.87,6.82,distance2));
}

vec3 wick_at(vec3 p, float t) {
	if(chamber_lights.w>.0)return to_lamp(p,p.x<chamber_lights.x?-1.:1.);
	if (wedding_fire) return vec3(.045*sin(t*4.11),.786+.055*sin(t*5.12),-1.25)-p;
	vec2 lane = mod(p.xz+vec2(11.,12.),vec2(22.,24.))-vec2(11.,12.);
	vec2 near_light = sign(lane)*vec2(3.,6.)-lane;
	return vec3(near_light.x,1.31-p.y,near_light.y);
}

// The red channel scatters farther into shadow than green and blue.
vec3 scatter_light(float nl) {
	vec3 cosine = max(vec3(0.),vec3(nl)+vec3(.36,.21,.145));
	return cosine * vec3(.735,.826,.873);
}

// Skin has a broad, rough reflection and a smaller oily highlight. Both
// follow the animated normals. A finite source radius limits sparkle on
// pores as the face turns or the camera pulls back.
float skin_lobes(vec3 n, vec3 v, vec3 l, float oil) {
	vec3 bisector=v+l;
	vec3 h=bisector*inversesqrt(max(1.e-6,dot(bisector,bisector)));
	float nh=sat(dot(n,h));
	float nl=sat(dot(n,l));
	float nv=sat(dot(n,v));
	float vh=sat(dot(v,h));
	float a2=mix(.088,.023,sat(oil*1.04));
	float d=1.-nh*nh*(1.-a2);
	float coat=a2/(d*d);
	float wide=1.-nh*nh*.788;
	float broad=.19/(wide*wide);
	float f=.028+.972*pow(1.-vh,5.);
	float cover=nl/((.74*nv+.26)*(.74*nl+.26));
	float reflectance=.078*f*cover;
	return min(.37,reflectance*(1.64*broad+(.991+1.14*oil)*coat))+.005*nl;
}

vec3 dermis(vec3 base, vec3 n, vec3 bent, vec3 bump, vec3 v,
			vec3 point, float open, float oil, float thin, float time, vec3 lens_right) {
	float sky = sat(.5+.5*bent.y);
	float day = dot(bent,DAY_KEY);
	float rear = dot(bent,SKY_EDGE);
	float edge = pow(1.-sat(dot(n,v)), 3.1);
	float key_cover = smoothstep(.11,.86,open);
	float shadow = mix(.36,1.,key_cover);
	// Cool open sky and diffuse sandstone bounce. Keep the transition
	// in the cheek and shoulder planes even when the key is behind them.
	vec3 sky_light = mix(vec3(.123,.096,.078),vec3(.316,.408,.577),sky);
	vec3 key = vec3(1.392,1.246,1.116)*scatter_light(day)*shadow*illumination.y;
	vec3 rim = vec3(.362,.425,.634)*scatter_light(rear);
	vec3 bounced = vec3(.134,.082,.059)*(1.-sky);
	// Longer wavelengths travel under the surface at the boundary
	// of shadow, including the ears, chin and sides of the nose.
	float boundary=1.-smoothstep(.02,.44,abs(day+.04));
	vec3 scatter=vec3(.109,.029,.006)*boundary*illumination.y;
	vec3 irradiance=sky_light+bounced+key+rim+scatter;
	float glint = skin_lobes(bump,v,DAY_KEY,oil);
	vec3 spec = glint*vec3(1.,.92,.819)*illumination.y + skin_lobes(bump,v,SKY_EDGE,oil)*vec3(.40,.475,.62);
	// Short, warm reflection on sunward vellus hair. The opposed edge
	// receives a cooler sky reflection on the fine hairs and the skin.
	vec3 peach = (vec3(.162,.106,.062)*(.136+sat(day))
		+vec3(.104,.134,.186)*sat(rear))*edge;
	vec3 through = thin*vec3(.204,.044,.015)*sat(-dot(n,DAY_KEY));
	if(chamber_lights.w>.0){
		// A soft side window plus a pair of real lamps. Skin, eyes and
		// fabric follow the same sources even when the camera cuts.
		vec3 window=normalize(vec3(-.77,.41,-.49));
		vec3 edge_colour=mix(vec3(1.57,1.451,1.21),vec3(.168,.304,.651),sunset);
		vec3 canopy=mix(vec3(.496,.398,.351),vec3(.212,.192,.27),sunset);
		irradiance=canopy*(.71+.57*sky)+edge_colour*scatter_light(dot(bent,window));
		spec=edge_colour*skin_lobes(bump,v,window,oil);
		peach*=.38;
		float lamp_scale=chamber_lights.w*(.36+.75*sunset);
		for(int i=0;i<2;i++){
			float side=float(i*2-1);
			vec3 o=to_lamp(point,side);
			float d2=dot(o,o);
			vec3 source=o*inversesqrt(d2+.0001);
			vec3 warmth=vec3(3.46,1.9,.864)*lamp_scale*flame_phase(side,time)/(.93+d2);
			irradiance+=warmth*(.132+scatter_light(dot(bent,source)));
			spec+=warmth*skin_lobes(bump,v,source,oil);
			peach+=warmth*edge*sat(dot(n,source))*.16;
		}
		peach+=edge_colour*edge*.22*sat(dot(n,window));
	}else if (sunset>.001) {
		vec3 to_fire = wick_at(point,time);
		float d2 = dot(to_fire,to_fire);
		vec3 l = to_fire*inversesqrt(max(.001,d2));
		float flux = (wedding_fire?2.46:1.38)*flutter(time)/(1.14+d2);
		vec3 fill = vec3(.323,.358,.56)*(.55+.46*sky);
		vec3 afterglow = normalize(vec3(-.77,.35,-.54));
		float late = dot(bent,afterglow);
		vec3 spillage = scatter_light(late)*vec3(1.032,.62,.349);
		vec3 embers = vec3(1.56,.74,.253)*flux;
		if(wedding_fire)embers*=illumination.y;
		else spillage*=illumination.y;
		vec3 lit = fill + spillage + .14*key + embers*(.165+scatter_light(dot(bent,l))*1.23);
		irradiance = mix(irradiance,lit,sunset);
		vec3 fire_spec = skin_lobes(bump,v,l,oil)*embers;
		fire_spec += vec3(.945,.61,.349)*skin_lobes(bump,v,afterglow,oil);
		spec = mix(spec,fire_spec,sunset);
		peach += sunset*edge*vec3(.32,.136,.054)*smoothstep(-.58,.46,late);
		if(wedding_fire){
			// A broad opening in the north of the pavilion lets the sky
			// pick out the features above the lower, moving flame.
			vec3 opening=normalize(vec3(.31,.633,.713));
			vec3 sky_tint=vec3(.28,.42,.648);
			vec3 veil=vec3(.138,.126,.18)+sky_tint*scatter_light(dot(bent,opening));
			irradiance=irradiance*vec3(.827,.894,.906)+veil*(.587+.33*sky);
			spec+=sky_tint*skin_lobes(bump,v,opening,oil)*1.21;
			peach+=edge*sky_tint*.24*smoothstep(-.12,.74,dot(n,opening));
		}
	}
	// The shaded side of a face picks up a broad return from the open
	// court. Work in the horizontal plane so tilting the camera never
	// pulls the bounce below the chin. Ease it out on the sunlit cheek.
	vec3 side=normalize(vec3(lens_right.x,.0,lens_right.z));
	vec3 eye_axis=cross(side,vec3(.0,1.,.0));
	vec3 card=normalize(.712*eye_axis-.693*side+vec3(.0,.396,.0));
	vec3 edge_light=normalize(.766*side-.576*eye_axis+vec3(.0,.48,.0));
	float wrap=sat(.61+.39*dot(n,v));
	float fill_weight=(1.-smoothstep(-.22,.873,day)*.79)*(.85+.15*sky);
	float soft_key=sat(.28+.72*dot(mix(n,bent,.45),card));
	vec3 bounce=mix(vec3(.587,.472,.386),vec3(.452,.277,.185),sunset);
	// A large source can tint the brow and cheek without flattening the
	// opposite temple. Maintain a soft gradient across the upper chest.
	float facing_card=smoothstep(-.35,.81,dot(n,card));
	irradiance+=bounce*soft_key*fill_weight*wrap*(.47+1.22*facing_card);
	float flag=smoothstep(-.23,.86,dot(bent,-side))*(1.-sat(day)*.87);
	irradiance*=mix(vec3(.792,.847,.914),vec3(1.055,1.032,1.017),flag);
	// Grazing sunlight on hair-fine skin detail and a soft reflected
	// glint above the cheekbone continue over the neck and shoulders.
	float separation=smoothstep(.02,.94,dot(n,edge_light))*(.064+.936*edge);
	vec3 rim_light=mix(vec3(.323,.256,.149),vec3(.432,.171,.054),sunset);
	peach+=rim_light*separation*.96;
	float edge_back=dot(bent,edge_light);
	irradiance+=mix(vec3(1.42,1.168,.832),vec3(1.5,.736,.333),sunset)
		*sat(edge_back)*smoothstep(-.12,.72,edge_back)*(.57+.43*sky);
	spec+=mix(vec3(1.,.93,.767),vec3(1.,.531,.24),sunset)
		*skin_lobes(bump,v,edge_light,oil)*.87;
	spec+=vec3(1.,.852,.698)*(.47+.15*sunset)*skin_lobes(bump,v,card,.58*oil)*fill_weight;
	// Short-range colour bleeding inside the ear and beneath the eyes.
	// Ease the occlusion over the thin planes of a face, leaving cloth
	// contact shadows intact. The grazing lobe is cooler under open sky.
	float thin_layer=sat(thin);
	float shelter=(1.-open)*open;
	float soft_edge=1.-sat(dot(v,bump));
	float reflected=soft_edge*soft_edge*sky*open;
	vec3 reflection=mix(vec3(.052,.069,.091),vec3(.071,.049,.031),sunset);
	spec+=reflection*reflected*(.507+.683*sat(oil));
	vec3 contact = mix(vec3(.23,.127,.098),vec3(1.),open*mix(.875,1.,open));
	contact+=vec3(.142,.074,.036)*shelter*(.63+.49*thin_layer);
	// The broad return from the open sky is cooler than the sand and
	// fire. Keep reflected light on the shaded side of a moving muscle.
	vec3 indirect=vec3(.046,.061,.083)*(.35+.65*sky)*(1.-soft_key*.58);
	float lightness=dot(irradiance,vec3(.248,.669,.083));
	irradiance=mix(irradiance,vec3(lightness),.093)+indirect;
	// Let the broad, cool fill wrap the far cheek while leaving a
	// deeper value below the jaw and on the underside of the arms.
	float roof=smoothstep(-.32,.83,dot(bent,edge_light));
	float shade=1.-smoothstep(.31,.95,lightness);
	vec3 soft_sky=mix(vec3(.094,.121,.159),vec3(.078,.094,.128),sunset);
	irradiance*=.954+.058*soft_key-.045*(1.-sky)*(1.-roof);
	irradiance+=soft_sky*shade*sky*(.61+.76*roof);
	through+=thin_layer*vec3(.052,.013,.004)*boundary*(1.-.46*open);
	vec3 colour = base*base*irradiance*contact;
	colour += through*contact + (spec*shadow + peach)*open;
	colour=max(vec3(.0),colour*illumination.x);
	// Compress the brightest reflection as a whole. Clipping each
	// channel to the framebuffer separately gives cheeks a flat red band.
	float hot=max(colour.r,max(colour.g,colour.b));
	float shoulder=max(.0,hot-.61);
	float rolled=hot-shoulder+shoulder/(1.+2.43*shoulder);
	colour*=rolled/max(.00001,hot);
	colour=mix(colour,vec3(rolled),.153*smoothstep(.0,.81,shoulder));
	vec3 skin=sqrt(colour);
	float value=dot(skin,vec3(.26,.65,.09));
	float roll=smoothstep(.19,.82,value);
	// Retain the warmth of the key, with less of an orange cast across
	// mid-tone skin. A common response keeps collars and jaws continuous.
	return mix(skin,vec3(value),.096+.048*sunset)*mix(.957,1.018,roll);
}

// Both surfaces are evaluated in a common rest frame attached to C7.
// The sternocleidomastoid runs diagonally from below each ear to the sternum.
vec3 archer_throat(vec3 base,vec3 at,vec3 normal){
 if(!neck_definition)return base;
 vec3 p=(throat_frame*vec4(at,1.)).xyz;
 float zone=smoothstep(-.075,-.023,p.y)*(1.-smoothstep(.054,.102,p.y));
 zone*=smoothstep(.007,.048,p.z)*(1.-smoothstep(.081,.128,p.z))*(1.-smoothstep(.062,.094,abs(p.x)));
 float line=abs(p.x)-.022-.446*p.y;
 float valley=exp(-pow(abs(line+.015)/.012,2.));
 float ridge=exp(-pow(abs(line)/.015,2.));
 float throat=exp(-pow(abs(p.x)/.016,2.)-pow(abs(p.y-.023)/.019,2.));
 float mouth=exp(-pow(abs(p.x)/.027,2.)-pow(abs(p.y+.008)/.014,2.));
 vec2 tc=vec2(p.x+p.y*.25,p.y)*5.839;
 float skin=texture(pores,tc).z-.5;
 float spot=.17*ridge-.068*valley+.094*throat-.087*mouth+skin*.13;
 float sheen=.024*ridge+.016*throat;
 vec3 modulated=base*vec3(1.093,1.074,1.03)*(1.+spot)+vec3(.038,.022,.018)+sheen;
 return mix(base,modulated,zone);
}
