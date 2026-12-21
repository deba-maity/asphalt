shader_type spatial;
render_mode unshaded,cull_disabled;
#include "res://mithila/space/promise/lamplight.gdshaderinc"
#include "res://mithila/space/promise/occluders.gdshaderinc"

uniform sampler2D strands : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 anchors[10];
uniform vec3 trail=vec3(.0);
uniform float grey=0.;
// Head-local length, flare and colour. Preserve the animated lip roots.
uniform vec3 beard_cut=vec3(0.);
varying vec3 surface;
varying vec3 along;
varying vec3 sight;
varying vec3 tint;
varying vec2 lock_uv;

void vertex(){
	int k=clamp(int(UV2.x),0,9);
	vec3 shifted=mix(anchors[k],anchors[1],fract(UV2.x));
	float fall=smoothstep(.006,.061,-VERTEX.y);
	float free_end=max(fall,UV2.y*.81)*smoothstep(.021,.067,VERTEX.z);
	VERTEX.y-=beard_cut.x*free_end;
	VERTEX.x*=1.+beard_cut.y*free_end;
	VERTEX.z+=beard_cut.x*.22*free_end*free_end;
	VERTEX+=shifted+trail*UV2.y;
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	surface=MODEL_NORMAL_MATRIX*NORMAL;
	along=MODEL_NORMAL_MATRIX*TANGENT;
	sight=CAMERA_POSITION_WORLD-p;
	lock_uv=UV;
	tint=vec3(1.);
	if(sunset>.001)tint=lit_at_dusk(p,normalize(surface),normalize(sight),TIME,.19);
	vec2 light=actor_light(p,normalize(surface),.36);
	tint*=sqrt(max(.05,light.x))*(.66+.34*light.y);
}

void fragment(){
	vec3 v=normalize(sight);
	vec3 n=normalize(surface);
	vec3 strand=normalize(along);
	vec3 axis=normalize(cross(n,strand));
	vec3 sample_hair=texture(strands,lock_uv).rgb;
	vec3 locks=texture(strands,lock_uv*vec2(.51,.791)+vec2(.32,.451)).rgb;
	sample_hair=mix(sample_hair,locks,.46);
	n=normalize(n+axis*(sample_hair.g-.5)*.74);
	vec3 key=normalize(vec3(-.46,.72,.55));
	float face=clamp(dot(n,v),.0,1.);
	float side=.5+.5*dot(n,key);
	// Streaks at the temples of the second visitor to Janaka's court.
	float melanin=clamp(mix(COLOR.r,.77,grey*smoothstep(.22,.79,sample_hair.r))+beard_cut.z,0.,1.);
	vec3 base=mix(vec3(.084,.061,.047),vec3(.87,.825,.769),melanin);
	float detail=clamp(.01+1.83*sample_hair.r,.43,1.43);
	// A wider curl breaks into fine fibres as it approaches the camera.
	float thread=lock_uv.x*3012.+3.6*sin(lock_uv.y*49.+lock_uv.x*78.);
	float visible=1.-smoothstep(.88,3.54,fwidth(thread));
	detail*=1.+(.224*cos(thread)+.118*sin(thread*1.74)) * visible;
	float grazing=pow(1.-face,3.);
	float t=dot(strand,normalize(v+key));
	float first=pow(max(.0,1.-t*t),42.);
	float second=pow(max(.0,1.-(t+.21)*(t+.21)),18.);
	float sparkle=(.69*first+.31*second)*smoothstep(.47,.91,side);
	float veil=.336+.677*COLOR.g;
	vec3 ambient=mix(vec3(.594,.585,.606),vec3(1.054,1.012,.97),smoothstep(.07,.84,side));
	vec3 gloss=vec3(.14,.125,.109)*sparkle+.105*grazing*vec3(.94,.89,.86);
	// A grey hair transmits more skylight than a dark moustache.
	// Roll the glint along the lock instead of lighting its root white.
	vec3 window=normalize(vec3(.641,.474,-.72));
	float through=dot(strand,normalize(v+window))-.108;
	float sheen=exp2(-39.*through*through);
	float lit=smoothstep(-.315,.65,dot(n,window));
	float silver=smoothstep(.32,.93,melanin);
	float broken=clamp(.811+.814*(sample_hair.r-.426),.34,1.12);
	gloss+=vec3(.117,.156,.193)*lit*(.37+.63*silver)*broken*(.63*sheen+.55*grazing);
	vec3 edge=mix(vec3(.167,.123,.081),vec3(.197,.153,.114),silver);
	gloss+=edge*grazing*(.16+.84*side)*broken;
	float shadow=1.-smoothstep(.041,.572,COLOR.g);
	base*=mix(vec3(1.),vec3(.735,.79,.843),shadow*silver);
	vec3 light=tint*(base*ambient*detail+gloss*veil)*veil;
	// Retain individual silver strands on the firelit side as well.
	vec3 peak=max(vec3(.0),light-.717);
	ALBEDO=light-peak+peak/(1.+2.41*peak);
}
