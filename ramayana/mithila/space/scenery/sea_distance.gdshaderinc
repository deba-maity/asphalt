// The ocean stage has a 148 m square surface inside an 83 m sky dome.
// Continue its slow colours beyond the mesh by intersecting the same
// viewing ray with mean sea level, on both sides of the join.
uniform bool ocean_view = false;

vec3 sea_air(float dusk,vec2 arc){
	float warmth=pow(max(.0,dot(arc,vec2(-.541,.841))),6.);
	vec3 day=vec3(.694,.799,.786)+vec3(.237,.074,-.068)*warmth;
	vec3 late=vec3(.362,.259,.402)+vec3(.517,.219,.047)*warmth;
	return mix(day,late,dusk);
}

vec3 distant_sea(vec2 eye_xz, float elevation_m, vec3 gaze, float dusk, float seconds, float travel){
	float slope=max(.001,-gaze.y);
	// A camera on the high deck can see several hundred metres farther
	// than one skimming the swell. Short fixed cutoffs left a wide blank
	// band under the sky on the lookout and summit routes.
	float metres=clamp(elevation_m/slope,1.,2380.);
	vec2 point=eye_xz+metres*gaze.xz-vec2(0.,travel);
	float depth=smoothstep(.001,.064,slope)*exp(-.00167*metres);
	// Sample three scales in the wind frame. A crossed pair of regular
	// waves formed a repeating diamond pattern in the high return views.
	// Use long, curved streaks for swell, then break them with choppy gusts.
	// Increase the footprint more rapidly along grazing rays.
	float fine=1.-smoothstep(81.,276.,metres);
	float band=1.-smoothstep(154.,584.,metres);
	float mip=clamp(log2(max(1.,metres/(73.*max(.21,slope*2.939)))),.0,4.1);
	vec2 wind=vec2(dot(point,vec2(.867,-.498)),dot(point,vec2(.498,.867)));
	float swell=textureLod(foam_map,wind*vec2(.00371,.00638)+seconds*vec2(-.0011,.0027),4.61+.33*mip).g-.437;
	vec2 current=wind+vec2(34.31,-118.97)*swell;
	current.x+=.188*wind.y;
	float stria=textureLod(foam_map,current.yx*vec2(.0637,.0153)+seconds*vec2(.037,.0049),3.172+mip).g-.437;
	vec2 spindrift=wind+vec2(-53.36,24.77)*stria;
	spindrift.x-=.371*wind.y;
	float chop=textureLod(foam_map,spindrift.yx*vec2(.1417,.0471)-seconds*vec2(.079,.009),2.94+mip).g-.437;
	float shade_level=clamp(2.681*swell+4.873*stria*band+3.727*chop*fine,-.311,.317);
	float glints=smoothstep(.071,.237,shade_level+1.971*chop)*fine;
	vec3 blue=mix(vec3(.086,.397,.457),vec3(.077,.137,.244),dusk);
	vec3 green=mix(vec3(.126,.496,.493),vec3(.074,.163,.219),dusk);
	vec3 water=mix(blue,green,smoothstep(-.027,.031,swell));
	water*=.967+shade_level;
	water+=vec3(.047,.103,.129)*glints;
	float beam=max(.0,dot(gaze.xz,vec2(-.541,.841)));
	float light=pow(beam,34.)*(.104+.63*smoothstep(.019,.197,shade_level+3.79*chop));
	water+=vec3(.66,.467,.19)*light*(.36+.51*dusk);
	return mix(sea_air(dusk,gaze.xz),water,.91*depth);
}
