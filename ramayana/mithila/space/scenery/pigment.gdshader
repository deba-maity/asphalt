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
uniform bool on_causeway = false;
uniform sampler2D road_light : filter_linear_mipmap, repeat_disable;
uniform bool citadel = false;
uniform bool refuge = false;
uniform bool standard = false;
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
	if (standard && surface_id==6) {
		// Keep all three bands tied to the staff. Folds reach the loose
		// lower ends at different times, including during the rain scene.
		vec3 pole=MODEL_MATRIX[3].xyz;
		float u=UV.x;
		float loose=UV.y;
		float t=TIME*3.261+dot(pole.xz,vec2(.351,.231))-loose*3.016;
		float billow=(.681+.319*sin(t))*(.242+.118*cos(6.28*u+t*1.172));
		float fold=sin(t*1.768+3.711*u-3.27*loose);
		VERTEX.x+=loose*(.188*sin(t)+.071*fold);
		VERTEX.y+=loose*loose*billow*.671;
		VERTEX.z+=loose*(billow+.082*fold);
		NORMAL=normalize(NORMAL+vec3(.287*loose*fold,.077*loose*cos(t),.0));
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
	if (sunset > .001 && !citadel) {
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
		// The street is 184 m above the courtyard lamp grid. Light the
		// copper roofs with a high moon and warm bounce from the alleys.
		vec3 moon = normalize(vec3(-.586,.69,-.428));
		float sky = smoothstep(-.59,.997,dot(n,moon));
		float edge = pow(1.-abs(clamp(dot(eye,n),-1.,1.)),3.);
		float above = smoothstep(178.,195.,p.y);
		vec3 cold = vec3(.28,.321,.51)+vec3(.236,.277,.312)*(sky+edge*.339);
		vec3 warm = vec3(.939,.396,.137)*(.154+.609*embers)*(.84-.36*n.y);
		diffuse = COLOR.rgb*(cold*(.626+.57*above)+warm)*(.73+.394*day);
		glint *= .438+.35*embers;
		if (surface_id == 4 || surface_id == 5) {
			float sheen = pow(max(.0,dot(n,normalize(moon+eye))),19.);
			glint += vec3(.311,.421,.791)*(sheen*.754+edge*.127);
		}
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
	else if (surface_id == 6) {
		// The weave sample is dyed saffron. Borrow the fabric structure
		// without losing the blue channel on peacock and indigo hangings.
		vec3 thread = texture(weave,UV).rgb;
		float fibre = dot(thread,vec3(.89,.42,.19));
		tile = mix(thread*1.36,vec3(.164+fibre*.98),smoothstep(.0,.32,COLOR.b-COLOR.r+.19));
	}
	else if (surface_id == 7) tile = texture(mineral,UV).rgb*1.61*(1.-.35*wet);
	else if (surface_id == 8) tile = vec3(1.);
	else if (surface_id == 9) {
		tile = texture(pierced,UV).rgb*1.25;
		gloss = vec3(1.,.497,.171)*(.23+.42*tile.r)*sunset;
		if (citadel) {
			float wick = sin(3.31*TIME+stone_uv.x);
			gloss *= 1.071+.27*fire+.052*wick;
		}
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
		tile = mix(vec3(.58),vec3(1.36),smoothstep(.163,.74,grain_y));
		tile *= 1.-.18*wet;
		vec3 eye = normalize(to_eye);
		float spec = pow(max(.0,dot(n,normalize(eye+vec3(-.38,.74,.554)))),29.);
		gloss = vec3(.29,.42,.51)*wet*(.15+.61*spec);
		if (surface_id == 14) {
			float fold = sin(q.x*1.56+q.y*.85+q.z*1.674+grain_y*5.76);
			float moss = smoothstep(.21,.76,n.y + .891*(grain_y-.36)+.167*fold);
			float bands = sin(q.y*7.4+q.x*.491+q.z*.31+4.19*fold+grain_y*7.2);
			float flakes = texture(timber,q.xy*vec2(.253,.183)+q.z*vec2(.157,.082)).g;
			float cut = smoothstep(.087,.44,flakes+.076*bands);
			tile *= mix(vec3(.89+.072*bands+.109*fold),vec3(.74,.936,.612),moss);
			tile *= .741+.438*cut;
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
		else if (surface_id == 11 && COLOR.r>COLOR.b+.16) {
			// Fissures cross more than one face of the same exposed lode.
			float fold = sin(q.x*3.14+q.z*2.65+grain_y*4.61);
			float vein = abs(sin(q.y*4.7+grain_y*6.46+q.x*1.77+q.z*.516+fold*.781));
			float ore = (1.-smoothstep(.014,.127+fwidth(vein),vein))*smoothstep(.12,.83,fold);
			gloss += vec3(.456,.263,.064)*ore*(.63+spec);
			tile *= .972+.146*fold-.147*smoothstep(.34,.81,n.y);
		}
	}
	if (standard && surface_id==6) {
		vec2 p=vec2(UV.x-.5,UV.y);
		float v=abs(p.x);
		float edge=min(abs(v-.414),abs(v-.477));
		vec2 badge=vec2(v,(p.y-.361)*2.831);
		float motif=abs(length(badge)-.209-.042*cos(atan(badge.y,v+.0001)*8.));
		float aa=max(.009,fwidth(p.x)*.783);
		float hem=1.-smoothstep(.041,.041+aa,abs(p.y-.771));
		float piping=1.-smoothstep(.011,.011+aa,min(motif,edge));
		float shine=.76+.17*sin(p.x*12.+p.y*8.+TIME*3.26);
		gloss+=vec3(.91,.618,.168)*shine*max(hem,piping);
		tile*=.726+.116*shine;
	}
	if (citadel && surface_id==0) {
		// Bonded masonry on the lower palace and watch houses. Fade
		// subpixel courses before they can shimmer across the skyline.
		vec2 brick=stone_uv*vec2(1.272,2.94);
		vec2 span=fwidth(brick);
		brick.x+=mod(floor(brick.y),2.)*.5;
		vec2 cell=fract(brick);
		vec2 joint=smoothstep(vec2(.008),vec2(.047)+.64*span,min(cell,1.-cell));
		float row=sin(dot(floor(brick),vec2(8.71,36.91)));
		float glaze=.5+.5*smoothstep(.81,1.,cell.y);
		float close=1.-smoothstep(.25,.79,max(span.x,span.y));
		tile*=mix(1.116, (.786+.292*joint.x*joint.y)*(.969+.169*row+.318*glaze),close);
		// Amber spill from the row of screened lamps, blue high in the shade.
		float band=pow(max(.0,cos(2.361*(model_point.y-.051))),4.);
		gloss+=vec3(.116,.041,.012)*band*(.431+.739*detail);
	}
	if (citadel && surface_id==5 && abs(normal_view.y)>.12) {
		// Copper tiles run down the roof slope. Use the local hip
		// orientation, including for the arcade roofs facing along X.
		vec3 faced=normalize(cross(dFdx(model_point),dFdy(model_point))+vec3(.000001));
		float u=abs(faced.x)>abs(faced.z)?model_point.z:model_point.x;
		vec2 cell=vec2(u*4.33,model_point.y*4.287);
		vec2 width=fwidth(cell);
		float fade=1.-smoothstep(.213,.873,max(width.x,width.y));
		float ridge=cos(cell.x*6.283185);
		float lip=1.-smoothstep(.026,.165,fract(cell.y));
		float metal=pow(.5+.5*ridge,6.);
		tile*=1.+(.169*ridge-.34*lip)*fade;
		gloss+=mix(vec3(.046,.061,.086),vec3(.112,.056,.024),fire)*metal*fade;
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
		// The orchard is repeated at four checkpoints. Keep reflections
		// and contact pools in court space as the scene origin changes.
		vec2 p = model_point.xz;
		float h = model_point.y;
		if (h <= .028 && abs(p.x) < 7.81) {
			vec2 seat = vec2(abs(p.x)-6.52,mod(p.y+.12,5.27)-2.635);
			float shade = smoothstep(.374,2.29,length(seat));
			vec2 delta = vec2(p.x,p.y+6.521);
			float distance_pool = length(delta);
			vec2 sill = abs(delta)-vec2(1.766,1.785);
			float shadow = exp(-4.37*length(max(sill,vec2(.0))));
			float arch = cos((p.y+.37*p.x)*1.192);
			vec2 bower = p*vec2(2.81,2.227)+.61*sin(p.yx*2.115);
			float crown = sin(bower.x+1.79*bower.y)+.677*cos(bower.y-bower.x*2.25);
			float beam = smoothstep(-.537,.82,arch+detail*.81+.371*crown);
			float ring = distance_pool*2.01;
			float theta = atan(p.y+6.521,p.x+.0001);
			float inset = abs(ring-6.172-.763*cos(theta*12.));
			float border = min(min(inset,abs(ring-7.491)),abs(ring-7.632));
			float petals = min(border,abs(ring-5.931-.69*cos(theta*12.)));
			float bronze = 1.-smoothstep(.022,.057+.57*fwidth(ring),petals);
			float seam = abs(abs(p.x)-4.451);
			bronze = max(bronze,1.-smoothstep(.013,.037,seam));
			float shine = .57+.43*pow(abs(sin(4.13*p.y+detail*3.61)),3.);
			ink = mix(ink,vec3(.677,.392,.138)*shine,.41*bronze);
			float warm = exp(-.032*distance_pool*distance_pool);
			float spill = smoothstep(1.83,5.88,abs(p.x));
			float lamps = exp(-1.17*pow(2.635-abs(seat.y),2.))*spill;
			vec2 entry = p*vec2(.74,1.)+vec2(.0,19.);
			float door = exp(-.127*dot(entry,entry));
			ink *= (1.023+.34*beam+warm*.483)*(.31+.69*shade);
			ink += warm*vec3(.046,.065,.039);
			ink += vec3(.207,.128,.043)*shade*(beam*spill+.411*lamps+.836*door);
			ink *= 1.-.71*shadow;
		} else if (surface_id == 9) {
			float flame = smoothstep(.35,.49,p.y);
			float pulse = sin(6.*TIME+p.x)+.431*sin(17.8*TIME+2.1*p.y);
			float shine = mix(.098+.044*tile.r,1.04+.076*pulse,flame);
			ink += vec3(1.,.673,.226)*shine;
		} else if (surface_id == 0 || surface_id == 3) {
			ink *= vec3(1.216,1.123,1.093);
		}
	}
	if (on_causeway) {
		// Continue the filmed bank shadows over the raised entrance walk.
		// Beyond the last tower, blend out before the edge of the field.
		vec2 shadow=texture(road_light,model_point.xz/48.+vec2(.5)).rg;
		float amount=smoothstep(-23.98,-21.3,model_point.z)*(1.-smoothstep(.03,.47,model_point.y));
		ink*=mix(vec3(1.),vec3(.52,.62,.74),amount*shadow.r);
		ink*=mix(vec3(1.),vec3(.76,.77,.79),amount*shadow.g);
	}
	ALBEDO = mix(ink,air,haze);
}
