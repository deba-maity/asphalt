// A common column of air between the camera and bark, leaves and banks.
// Using the same extinction on both materials keeps trunks inside the haze.
float woodland_fog(float metres,float height){
	float low=1.-smoothstep(1.1,12.,height);
	return (.06+.026*low)*smoothstep(2.,33.,metres)
		+(.305+.124*low)*smoothstep(13.,78.,metres)
		+.17*smoothstep(72.,104.,metres);
}

vec3 woodland_light(float late,float facing_sun){
	vec3 day=mix(vec3(.484,.618,.649),vec3(.755,.65,.454),facing_sun);
	vec3 evening=mix(vec3(.261,.302,.44),vec3(.566,.314,.265),facing_sun);
	return mix(day,evening,late);
}
