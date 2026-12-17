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

float sat(float a) { return clamp(a,0.,1.); }

vec3 wick_at(vec3 p, float t) {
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

float skin_lobes(vec3 n, vec3 v, vec3 l, float oil) {
	float h = sat(dot(n,normalize(v+l)));
	float facing = sat(dot(n,v));
	float fresnel = 1.+2.1*pow(1.-facing,4.);
	float wrap = smoothstep(-.13,.38,dot(n,l));
	float scatter = .036*pow(h,15.);
	float coat = .104*pow(h,56.)+.084*pow(h,164.);
	return (scatter+oil*coat)*wrap*fresnel;
}

vec3 dermis(vec3 base, vec3 n, vec3 bent, vec3 bump, vec3 v,
			vec3 point, float open, float oil, float thin, float time) {
	float sky = sat(.5+.5*bent.y);
	float day = dot(bent,DAY_KEY);
	float rear = dot(bent,SKY_EDGE);
	float edge = pow(1.-sat(dot(n,v)), 3.1);
	float key_cover = smoothstep(.11,.86,open);
	float shadow = mix(.36,1.,key_cover);
	// Cool open sky and diffuse sandstone bounce. Keep the transition
	// in the cheek and shoulder planes even when the key is behind them.
	vec3 sky_light = mix(vec3(.146,.109,.091),vec3(.341,.442,.613),sky);
	vec3 key = vec3(1.392,1.246,1.116)*scatter_light(day)*shadow*illumination.y;
	vec3 rim = vec3(.362,.425,.634)*scatter_light(rear);
	vec3 bounced = vec3(.134,.082,.059)*(1.-sky);
	vec3 irradiance = sky_light + bounced + key + rim;
	float glint = skin_lobes(bump,v,DAY_KEY,oil);
	vec3 spec = glint*vec3(1.,.92,.819)*illumination.y + skin_lobes(bump,v,SKY_EDGE,oil)*vec3(.40,.475,.62);
	// Short, warm reflection on sunward vellus hair. The opposed edge
	// receives a cooler sky reflection on the fine hairs and the skin.
	vec3 peach = (vec3(.162,.106,.062)*(.136+sat(day))
		+vec3(.104,.134,.186)*sat(rear))*edge;
	vec3 through = thin*vec3(.204,.044,.015)*sat(-dot(n,DAY_KEY));
	if (sunset>.001) {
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
	}
	vec3 contact = mix(vec3(.23,.127,.098),vec3(1.),open*mix(.875,1.,open));
	vec3 colour = base*base*irradiance*contact;
	colour += through*contact + (spec*shadow + peach)*open;
	return sqrt(max(vec3(.0),colour*illumination.x));
}
