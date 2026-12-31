shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
#include "res://mithila/space/promise/lamplight.gdshaderinc"
#include "res://mithila/space/promise/air.gdshaderinc"

uniform sampler2D stone : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D carving : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D pierced : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D timber : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D mineral : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D weave : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tiles : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 city_tint = vec3(1.0);
uniform bool summit_guest = false;
uniform bool citadel = false;
uniform bool refuge = false;
uniform float fire = 0.;
uniform vec2 pool_light = vec2(0.,0.);
varying flat int surface_id;
varying vec3 diffuse;
varying vec3 glint;
varying float haze;
varying vec2 stone_uv;
varying float wet;
varying vec3 model_point;
varying vec3 normal_view;
varying vec3 to_eye;

void vertex() {
	// Each surface shares the same district textures and one light rig.
	surface_id = int(floor(COLOR.a * (255.0 / 16.0)));
	vec3 p = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	if (surface_id == 8) {
		float motion = smoothstep(-.14,1.14,p.y);
		float sway = sin(1.55*TIME + dot(p.xz,vec2(.676,.411)))+.38*sin(2.35*TIME+p.z*.724);
		VERTEX.x += sway*motion*.061;
	}
	vec3 n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	vec3 eye = normalize(CAMERA_POSITION_WORLD-p);
	model_point = VERTEX;
	normal_view = n;
	to_eye = eye;
	vec3 key = normalize(vec3(-.364,.743,.561));
	float facing = dot(key,n);
	float day = smoothstep(-.25,.84,facing);
	vec3 bounce = mix(vec3(.41,.33,.31),vec3(.61,.73,.85),n.y*.5+.5);
	vec3 lamps = vec3(1.);
	if (sunset > .001) {
		lamps = lit_at_dusk(p,n,eye,TIME,.16);
	}
	vec3 light = mix(bounce, vec3(1.16,1.068,.93),day);
	wet = surface_id == 7 ? (1.-smoothstep(-.18,.065,p.y)) : 0.;
	if (surface_id <= 2) light *= city_tint;
	stone_uv = vec2(abs(n.y)>.67 ? p.x : dot(p.xz,normalize(n.zx*vec2(1.,-1.)+vec2(.001))),abs(n.y)>.67 ? p.z : p.y);
	glint = vec3(.0);
	if (surface_id == 4 || surface_id == 5) {
		vec3 r = reflect(-eye,n);
		float spec = pow(max(0.,dot(n,normalize(eye+key))),35.);
		float edge = pow(max(0.,1.-abs(r.y-.13)),7.);
		float polish = surface_id == 4 ? 1. : .34;
		light *= .75+.33*smoothstep(-.1,.83,r.y);
		glint = polish*vec3(1.,.772,.487)*(.25*edge+.77*spec+.067*day)*lamps;
	}
	if (surface_id >= 11 && surface_id <= 13) {
		// The ocean stage is raised 184 m above the ground maps.
		wet = 1.-smoothstep(.03,1.12,p.y-184.);
		lamps = mix(vec3(1.),vec3(.52,.48,.599),sunset);
		light = mix(vec3(.41,.42,.49),vec3(1.23,1.14,.98),day);
		if (surface_id == 12) light += vec3(.23,.12,.05);
	}
	if (surface_id == 8) {
		// Leaf blades catch light through the back as well as the front.
		light = mix(vec3(.49,.53,.47),vec3(1.22,1.15,.89),.36+.64*abs(facing));
	}
	float foot = .63+.37*smoothstep(-.08,.73,p.y);
	diffuse = COLOR.rgb * light * lamps * foot;
	if (citadel) {
		float embers = fire*(1.-smoothstep(181.,197.,p.y));
		diffuse *= vec3(.537,.542,.767) + embers*vec3(.683,.216,.106);
		glint *= .517+.37*embers;
	}
	float metres = distance(p,CAMERA_POSITION_WORLD);
	haze = surface_id == 14 ? woodland_fog(metres,p.y) : smoothstep(19.,116.,metres)*.56;
}

void fragment() {
	vec3 grain = texture(stone,stone_uv*.59).rgb;
	float detail = dot(grain,vec3(.26,.57,.17));
	vec3 gloss = vec3(0.);
	vec3 tile = vec3(.49+.81*detail);
	if (surface_id == 1) tile = texture(carving,UV).rgb*1.32;
	else if (surface_id == 2) tile = texture(pierced,UV).rgb*1.48;
	else if (surface_id == 3) tile = texture(timber,UV*vec2(.91,.47)).rgb*1.36;
	else if (surface_id == 6) tile = texture(weave,UV).rgb*1.36;
	else if (surface_id == 7) tile = texture(mineral,UV).rgb*1.61*(1.-.35*wet);
	else if (surface_id == 8) tile = vec3(1.);
	else if (surface_id == 9) {
		tile = texture(pierced,UV).rgb*1.25;
		gloss = vec3(1.,.497,.171)*(.23+.42*tile.r)*sunset;
		if (citadel) gloss *= 1.082+.234*fire;
	}
	else if (surface_id == 10) {
		// Pool light around the perimeter and contact under each post.
		vec2 q = abs(UV);
		float shade = smoothstep(.24,.69,length(q-vec2(1.44)));
		float border = smoothstep(1.3,1.86,max(q.x,q.y));
		float occlusion = .39+.44*shade+.22*border;
		tile = texture(tiles,UV*.361).rgb*1.52*occlusion;
	}
	else if (surface_id == 15) {
		vec2 p = model_point.xz;
		float radius = length(p/vec2(3.417,2.536));
		vec2 wave = texture(mineral, p*.191+vec2(.043,-.031)*TIME).rg
			- texture(mineral, p*.116+vec2(-.024,.037)*TIME).gb;
		vec2 spread = p-pool_light+wave*.51;
		float rings = sin(17.*length(spread)+14.*wave.y-4.*TIME);
		float glimmer = smoothstep(.37,1.,rings)*smoothstep(-.016,.157,wave.x);
		glimmer += .44*smoothstep(.063,.176,wave.y);
		float close_light = 1.-smoothstep(.21,2.26,length(spread));
		tile = mix(vec3(.079,.214,.267),vec3(.167,.419,.411),smoothstep(.24,.93,radius));
		tile *= (.86+.51*wave.y)*(1.-.57*smoothstep(.81,1.,radius));
		gloss = vec3(.053,.137,.149)*glimmer + vec3(1.,.578,.218)*close_light*(.148+.42*glimmer);
	}
	else if (surface_id >= 11) {
		// Anchor strata to the moving rock. Blend projections across
		// facets so even overhangs and the lip avoid long texture streaks.
		vec3 n = normalize(normal_view);
		vec3 axes = abs(n);
		axes *= axes;
		vec3 q = model_point*vec3(.327,.513,.327);
		vec3 rock = texture(mineral,q.zy).rgb*axes.x + texture(mineral,q.xz).rgb*axes.y + texture(mineral,q.xy).rgb*axes.z;
		float grain_y = dot(rock,vec3(.23,.58,.19));
		float vein = abs(sin(q.y*7.+grain_y*3.46+q.x*.87+q.z*.516));
		float ore = 1.-smoothstep(.014,.135+fwidth(vein),vein);
		tile = mix(vec3(.58),vec3(1.36),smoothstep(.163,.74,grain_y));
		tile *= 1.-.18*wet;
		vec3 eye = normalize(to_eye);
		float spec = pow(max(.0,dot(n,normalize(eye+vec3(-.38,.74,.554)))),29.);
		gloss = vec3(.29,.42,.51)*wet*(.15+.61*spec);
		if (surface_id == 14) {
			float moss = smoothstep(.21,.76,n.y + .891*(grain_y-.36));
			float bands = sin(q.y*11.7+q.x*.491+q.z*.31+grain_y*2.7);
			tile *= mix(vec3(.89+.047*bands),vec3(.71,.947,.593),moss);
			tile *= .63+.37*smoothstep(-.14,.621,model_point.y);
		}
		if (surface_id == 13) {
			vec2 at = model_point.xz;
			float ring = length(at*vec2(.86,1.));
			float moss = smoothstep(1.45,2.55,ring+.375*(grain_y-.5))*smoothstep(-.37,.28,at.y);
			tile *= mix(vec3(1.),vec3(.39,.61,.52),moss);
			if (summit_guest) {
				vec2 feet = (at-vec2(-.624,.172))*vec2(1.,.81);
				float contact = 1.-smoothstep(.12,.97,length(feet*vec2(1.26,.711)));
				vec2 cast = (feet-vec2(.281,-.261))*mat2(vec2(.731,-.682),vec2(.682,.731));
				tile *= 1.-.336*contact-.31*(1.-smoothstep(.25,1.31,length(cast*vec2(.68,1.23))));
			}
		}
		if (surface_id == 12) gloss += vec3(.426,.237,.037)*(.23+.36*grain_y+spec);
		else if (COLOR.r>COLOR.b+.16) gloss += vec3(.39,.211,.078)*ore*(.46+spec);
	}
	float groove = dot(tile,vec3(.18,.69,.13));
	float relief = clamp(dFdx(groove)*.51-dFdy(groove)*.76,-.095,.09);
	vec3 ink = diffuse*tile*(1.+relief)+glint+gloss;
	vec3 air = mix(vec3(.773,.752,.663),vec3(.256,.283,.369),sunset);
	if (citadel) air = vec3(.131,.159,.311) + vec3(.243,.061,.035)*fire;
	if (surface_id == 14) {
		float toward = max(.0,dot(-normalize(to_eye),normalize(vec3(-.364,.743,.561))));
		air = woodland_light(min(1.,1.256*sunset),pow(toward,5.));
	}
	if (refuge) {
		// Water court. Broad light from above and pools under the lamps.
		vec2 p = model_point.xz;
		float h = model_point.y;
		if (h <= .028 && abs(p.x) < 7.81) {
			vec2 seat = vec2(abs(p.x)-5.97,mod(p.y+.12,5.27)-2.635);
			float shade = smoothstep(.086,2.22,length(seat));
			float distance_pool = length(vec2(p.x,p.y+6.521));
			float arch = cos((p.y+.37*p.x)*1.192);
			float beam = smoothstep(-.51,.81,arch+detail*.77);
			float ring = distance_pool*2.01;
			float theta = atan(p.y+6.521,p.x+.0001);
			float inset = abs(ring-6.172-.763*cos(theta*12.));
			float border = min(min(inset,abs(ring-7.491)),abs(ring-7.632));
			float petals = min(border,abs(ring-5.931-.69*cos(theta*12.)));
			float bronze = 1.-smoothstep(.026,.068+fwidth(ring),petals);
			float seam = abs(abs(p.x)-4.451);
			bronze = max(bronze,1.-smoothstep(.013,.037,seam));
			float shine = .67+.33*pow(abs(sin(4.13*p.y+detail*3.61)),3.);
			ink = mix(ink,vec3(.773,.477,.164)*shine,.544*bronze);
			float warm = exp(-.032*distance_pool*distance_pool);
			ink *= (1.47+.41*beam+warm*.63)*(.413+.587*shade);
			ink += warm*vec3(.089,.075,.034);
			ink += vec3(.227,.141,.047)*beam*shade*smoothstep(1.83,5.88,abs(p.x));
		} else if (surface_id == 9) {
			vec3 offset = model_point-vec3(.0,1.294,.612);
			float flame = .97*smoothstep(.35,.49,p.y)+.47*exp(-4.*dot(offset,offset));
			ink += vec3(1.,.673,.226)*(.15+.059*sin(6.*TIME+p.x)+flame);
		} else if (surface_id == 0 || surface_id == 3) {
			ink *= vec3(1.216,1.123,1.093);
		}
	}
	ALBEDO = mix(ink,air,haze);
}
