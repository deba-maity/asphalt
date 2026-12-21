// Shared timing for each instanced actor and the projected silhouette.
// Preserve the nominal rate but vary the holds, pauses and effort.
float local_time(float clock,float seed){
	return clock*mix(.82,1.17,seed)+37.91*seed;
}

float work_cycle(float now,float formal,float seed,float carrying,float stride_wave,float memory,int trade,float attention) {
	// A reader holds the leaves up across a long thought. The water jar
	// rises quickly, and the bead counter keeps a shorter rhythm.
	float pace=(trade==2?.539:(trade==5?1.16:(trade==4?.413:.806)));
	float rate=mix(pace,.462,formal);
	float swing=now*rate+.32*sin(now*1.27)+.52*sin(now*.42+seed);
	float t=smoothstep(.06,.94,.5-.5*cos(swing));
	float interest=.5+.5*cos(now*.312+seed*7.5);
	t*=mix(.39,1.,smoothstep(.04,.55,interest));
	if(trade==2)t=smoothstep(.06,.78,t);
	if(trade==5)t=.23+.659*t;
	float greet=(trade==3||trade==6)?.974:(trade==1?.763:.266);
	t=mix(t,greet,attention);
	// Draw in a basket to travel. Finish the greeting at the destination.
	t=mix(t,.097+.036*stride_wave,carrying);
	return mix(t,.21,memory*.83);
}

float anticipation(float moment,float seed) {
	float local=moment-.31*seed;
	return smoothstep(.16,1.01,local)*(1.-smoothstep(1.48,2.36,local));
}
