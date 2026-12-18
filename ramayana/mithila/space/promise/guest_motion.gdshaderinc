// Shared timing for each instanced actor and the projected silhouette.
// Preserve the nominal rate but vary the holds, pauses and effort.
float local_time(float clock,float seed){
	return clock*mix(.82,1.17,seed)+37.91*seed;
}

float work_cycle(float now,float formal,float seed,float carrying,float stride_wave,float memory) {
	float rate=mix(.806,.462,formal);
	float swing=now*rate+.32*sin(now*1.27)+.52*sin(now*.42+seed);
	float t=smoothstep(.06,.94,.5-.5*cos(swing));
	float interest=.5+.5*cos(now*.312+seed*7.5);
	t*=mix(.39,1.,smoothstep(.04,.55,interest));
	// Draw in a basket to travel. Finish the greeting at the destination.
	t=mix(t,.097+.036*stride_wave,carrying);
	return mix(t,.21,memory*.83);
}

float anticipation(float moment,float seed) {
	float local=moment-.31*seed;
	return smoothstep(.16,1.01,local)*(1.-smoothstep(1.48,2.36,local));
}
