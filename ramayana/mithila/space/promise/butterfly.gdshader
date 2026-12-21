shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec3 walker=vec3(0.);
varying vec2 markings;
varying float incidence;
varying float fore;
varying float wing;
void vertex(){
	vec3 perch=MODEL_MATRIX[3].xyz;
	float seed=INSTANCE_CUSTOM.x;
	float phi=seed*128.91;
	float hour=TIME*(.071+.046*INSTANCE_CUSTOM.w)+seed;
	float loop=fract(hour);
	float air=smoothstep(.134,.342,loop)*(1.-smoothstep(.731,.979,loop));
	// Lift when the walking party approaches. Return to the same clump
	// after they have passed, with the two pairs of wings folded up.
	float alert=1.-smoothstep(.785,2.547,distance(walker.xz,perch.xz));
	air=max(alert,air);
	float t=TIME*(1.884+.523*INSTANCE_CUSTOM.y)+phi;
	float dist=distance(CAMERA_POSITION_WORLD,perch);
	float beat=t*19.7+sin(4.*t)*1.624;
	float hinge=mix(1.183+.23*sin(t*1.53),.311+.994*sin(beat),air);
	float f=COLOR.g;
	wing=COLOR.r;
	fore=f;
	hinge+=.085*(1.-f)*cos(beat);
	vec2 circle=vec2(sin(t),cos(t));
	vec3 path=air*vec3(circle.x*(.782+.451*INSTANCE_CUSTOM.z),
		.752+.216*sin(t*1.567)+.106*sin(beat*.25)+.268*alert,circle.y*.914);
	float yaw=1.57-t+phi*.274+.21*sin(.7*t);
	float c=cos(yaw),s=sin(yaw);
	vec3 front=vec3(s,.117*cos(t*1.567)*air,c);
	vec3 right=vec3(c,.196*air,-s);
	vec3 up=cross(front,right);
	float width=VERTEX.x*mix(1.,cos(hinge),wing);
	float y=VERTEX.y+abs(VERTEX.x)*sin(hinge)*wing;
	float size=(.785+.424*INSTANCE_CUSTOM.y)*smoothstep(.92,1.72,dist)*(1.-smoothstep(13.,21.,dist));
	mat2 spin=mat2(vec2(cos(phi*.274),-sin(phi*.274)),vec2(sin(phi*.274),cos(phi*.274)));
	path.xz=spin*path.xz;
	VERTEX=path+size*(width*right+y*up+VERTEX.z*front);
	markings=INSTANCE_CUSTOM.yz;
	incidence=.771+.298*abs(cos(hinge+.641*sign(width)));
}
void fragment(){
	vec3 edge=vec3(.071,.064,.045);
	vec3 colour=edge;
	if(wing>.5){
		vec2 p=UV;
		float line=1.-smoothstep(.027,.063,abs(fract(p.x*(fore>.5?8.:6.)+.117*sin(p.y*4.))-.5));
		float margin=smoothstep(.069,.133,p.x)*(1.-smoothstep(.891,.976,p.x));
		float band=(1.-smoothstep(.704,.812,p.y))*smoothstep(.114,.417,p.y);
		vec3 scales=markings.x<.342?vec3(.983,.647,.089):(markings.x<.623?vec3(.235,.739,.867):vec3(.995,.85,.433));
		float speck=length(vec2(fract(p.x*7.)-.5,(p.y-.887)*7.));
		colour=mix(edge,scales,band*margin*(1.-.784*line)*(.86+.211*fore));
		colour=mix(colour,vec3(1.,.937,.724),1.-smoothstep(.109,.235,speck));
	}
	ALBEDO=colour*incidence;
}
