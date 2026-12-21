shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// A cluster of small, cupped petals is instanced once for each nearby
// flowering tree. The coordinates in UV2 describe the point of release.
// The same wind phase drives the attached flowers and the detached ones.
uniform float evening=0.;
uniform vec3 passer=vec3(1000.);
uniform bool avenue=false;
uniform float footfall=.0;
varying vec2 petal;
uniform vec2 rivers[3];
uniform float distance_limit=30.;
uniform float ground_y=.004;
uniform bool islet=false;
varying vec3 pigment;

void vertex(){
	vec3 trunk=MODEL_MATRIX[3].xyz;
	float sp=round(INSTANCE_CUSTOM.x*10.);
	bool flower=sp>3.;
	float seed=INSTANCE_CUSTOM.y;
	float radius=length(MODEL_MATRIX[0].xyz);
	float theta=seed*27.2;
	float s=sin(theta), c=cos(theta);
	vec2 scatter=mat2(vec2(c,s),vec2(-s,c))*UV2;
	vec2 start=trunk.xz+scatter*radius;
	float initial=seed*2.3+COLOR.x+COLOR.w*.47;
	float rate=.057+.041*COLOR.z;
	float clock=fract(initial+TIME*rate);
	float flying=UV.y;
	float drop=clamp(clock*1.58,0.,1.);
	float flight=flying*(1.-smoothstep(.842,1.,drop));
	float phi=23.7*COLOR.y+theta;
	float gust=sin(dot(start,vec2(.442,.731))+TIME*.903);
	float variation=sin(dot(start,vec2(1.049,-1.378))+TIME*1.697);
	float flutter=phi+TIME*(3.03+1.52*COLOR.z);
	float wobble=sin(flutter);
	float turn=phi+flight*(1.19*wobble+1.9*drop+gust);
	float roll=flight*(.72+1.01*cos(flutter*.79)+.72*gust);
	float h=(1.-drop)*(.72+.38*COLOR.z)*radius;
	float glide=drop*drop*(3.-2.*drop);
	float release=TIME-clock/rate;
	// A gust crosses the alley in waves. Each petal keeps the gust
	// direction it had at release, even when the next gust turns.
	float eddy=sin(.537*release+.184*trunk.x-.397*trunk.z);
	vec2 downwind=vec2(.789+.571*eddy,.893*cos(.412*release+seed*7.6));
	vec2 drift=downwind*(1.42+COLOR.w*2.08);
	if(flying<.5)drift=vec2(cos(phi),sin(phi))*(1.19+1.03*COLOR.g);
	vec2 pos=start+drift*mix(.77,glide,flying);
	pos+=flight*(vec2(.42*gust+.26*wobble,.22*variation+.28*cos(flutter*.673)));
	float lift=(h+.092*sin(flutter*2.0)*min(1.,h*2.27))*flying;
	float landed=max(0.,clock-.633);
	lift+=flying*.042*abs(sin(landed*54.))*exp(-landed*34.);
	// The smallest dry leaves lift at the edge of a passing foot,
	// then flutter back. Never place a petal over the camera lens.
	vec2 offset=pos-passer.xz;
	float distance_to_foot=length(offset);
	float proximity=1.-smoothstep(.273,.906,distance_to_foot);
	float toss=footfall*proximity*(1.-smoothstep(.025,.497,lift))*smoothstep(.19,.73,COLOR.w);
	pos+=(offset*.573+vec2(.157*gust,.091*variation))*toss;
	lift+=toss*(.081+.059*cos(flutter));
	roll+=toss*1.66*gust;
	turn+=toss*(2.31+variation);
	vec3 ctr=vec3(pos.x,ground_y+.003*COLOR.b+lift,pos.y);
	float dist=distance(ctr,CAMERA_POSITION_WORLD);
	float size=(.059+.066*COLOR.w)*(flower?1.:1.28);
	if(avenue&&flower)size*=1.095+.127*flight;
	float blink=smoothstep(0.,.047,clock)*(1.-smoothstep(.893,1.,clock));
	size*=mix(1.,blink,flying);
	size*=smoothstep(1.13,2.42,dist)*(1.-smoothstep(distance_limit*.65,distance_limit,dist));
	if(!flower && COLOR.g<.53)size=0.;
	for(int i=0;i<3;i++){
		if(pos.y>rivers[i].x-.21 && pos.y<rivers[i].y+.21)size*=smoothstep(.1,.36,lift);
	}
	if(islet && (pos.x< -4.683+.48*sin(pos.y*.29)+.18*cos(pos.y*.74) || pos.x>6.27))size*=smoothstep(.1,.36,lift);
	// Roll around the long axis while air-borne. The shallow crease and
	// the tips remain above the paving after the short landing bounce.
	vec3 along=vec3(cos(turn),0.,sin(turn));
	vec3 across=vec3(-along.z,0.,along.x);
	vec3 blade=across*cos(roll)+vec3(0.,sin(roll),0.);
	vec3 up=cross(blade,along);
	vec3 shaped=along*VERTEX.x+blade*VERTEX.z*(flower?1.:.58)+up*VERTEX.y;
	shaped.y+=.48*flight*VERTEX.x*wobble;
	vec3 world=ctr+size*shaped;
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(world,1.);
	vec3 light=normalize(vec3(-.364,.743,.561));
	float lum=.716+.297*abs(dot(up,light))+.172*flight;
	petal=vec2(UV.x,VERTEX.z);
	float rim=smoothstep(.04,.92,UV.x);
	vec3 col=mix(vec3(.282,.41,.079),vec3(.815,.552,.113),COLOR.y);
	if(sp==4.)col=mix(vec3(.87,.193,.318),vec3(1.,.847,.82),rim*.68+.32*COLOR.z);
	if(sp==5.)col=mix(vec3(.96,.66,.192),vec3(1.,.994,.876),rim);
	if(sp==6.)col=mix(vec3(.93,.354,.044),vec3(1.,.875,.286),rim);
	if(sp==7.)col=mix(vec3(.584,.086,.023),vec3(1.,.413,.049),rim);
	pigment=col*lum*mix(.68,1.08,rim)*mix(vec3(1.),vec3(.497,.55,.75),evening);
}

void fragment(){
	float across=petal.y/max(.29,petal.x+.186);
	float pixel=fwidth(across);
	float curve=across*6.38+.136*sin(6.9*petal.x+petal.y);
	float vein=1.-smoothstep(.0,.163,abs(fract(curve)-.5));
	float broad=1.-smoothstep(.0,.043,abs(across));
	float relief=(.097*vein+.119*broad)*(1.-smoothstep(.026,.17,pixel));
	float edge=smoothstep(.146,.303,abs(petal.y));
	ALBEDO=pigment*(1.-relief+.079*edge);
}
