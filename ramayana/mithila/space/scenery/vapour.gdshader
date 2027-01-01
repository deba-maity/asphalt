shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, depth_draw_never;

// The GLB is a closed local volume. Draw its far face once and integrate
// back to front along the ray. Neighbours can overlap without drawing the
// same eight internal spheres at very low altitude.
uniform sampler2D turbulence : filter_linear_mipmap, repeat_enable;
uniform sampler2D billows : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform float evening = 0.;
uniform int bank_type = 0; // trail, storm, cooking smoke, signal or lookout
varying vec3 eye;
varying vec3 face;
varying vec2 phase;
varying vec3 beam;

void vertex(){
	vec3 delta=CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz;
	vec3 x=MODEL_MATRIX[0].xyz;
	vec3 y=MODEL_MATRIX[1].xyz;
	vec3 z=MODEL_MATRIX[2].xyz;
	eye=vec3(dot(x,delta)/dot(x,x),dot(y,delta)/dot(y,y),dot(z,delta)/dot(z,z));
	face=VERTEX;
	// Keep the texture anchored to the moving front, including its turn.
	vec2 turn=normalize(x.xz+vec2(.00001,.0));
	phase=vec2(.611*turn.x+.913*sin(9.83*turn.y),.312*turn.y+.414*sin(5.28*(turn.x-turn.y)));
	vec3 light=normalize(vec3(-.47,mix(.934,.267,evening),.771));
	beam=vec3(dot(normalize(x),light),dot(normalize(y),light),dot(normalize(z),light));
}

float falloff(vec3 p){
	return 1.-dot(p,p);
}

vec2 column(vec3 p,vec2 drift,float lod){
	// Advect large folds and small wisps separately, wrapping around the
	// vertical surface instead of letting either follow the camera.
	vec2 uv=vec2(p.x+.371*p.z,p.y-.743*p.z);
	float time=TIME*.017;
	vec2 shift=vec2(phase.x+.047*sin(time+phase.y),.487+.081*phase.y+.059*cos(time));
	vec2 arc=vec2(.106*p.x+.022*p.z,-.361*p.y-.054*p.z)+shift;
	vec3 cloud=textureLod(billows,arc,lod).rgb;
	vec2 slip=vec2(.139*p.z+.081*p.x,-.196*p.y-.109*p.x+.097*p.z);
	vec3 draft=textureLod(billows,slip+vec2(.317-shift.x,.513+.072*sin(time)),lod+.53).rgb;
	vec2 curl=textureLod(turbulence,uv*.117+phase+drift,lod+1.46).rg-vec2(.633,.437);
	vec2 gust=textureLod(turbulence,uv.yx*.379+.161*curl+phase-drift*1.63,lod+.46).rg-vec2(.633,.437);
	float turbulence_y=clamp(curl.y*3.47+gust.x*1.543+gust.y*1.17,-.413,.471);
	float s;
	float fold=cloud.g+.513*draft.g-.576;
	if(bank_type==2 || bank_type==3){
		// These are hearth plumes. Retain distinct dark cooking fires and
		// the single taller white signal beyond the river.
		p.xz+=.117*vec2(sin(p.y*5.+phase.x),cos(p.y*3.7))+curl*.471;
		s=falloff(p*vec3(1.755,1.037,1.658))+.637*fold;
	}else{
		// The broad dark base gives the exact flying clearance. The upper
		// outline comes from two views through the distant cloud mass.
		float x=abs(p.x);
		float width=max(.0,x-.53);
		vec3 lower=vec3(width*2.48,(p.y+.237)*1.337,p.z*1.534);
		float bank=falloff(lower);
		float core=falloff((p-vec3(.063,.109+.117*phase.x,.037))*vec3(1.026,1.074,1.117));
		float crown=core*.688-.389+fold*.831;
		if(bank_type==1){
			s=max(bank*.721+fold*.294-.013,crown);
		}else if(bank_type==4){
			// The gap above or below this line is the returning scout's
			// bearing, even when the background clouds are also bright.
			s=max(bank*.744+fold*.461-.146,crown+.168);
		}else{
			s=max(bank*.448+fold*.654-.28,crown-.081);
		}
	}
	vec3 box=min(vec3(1.,1.07,.931)-p,vec3(1.,.99,.931)+p);
	float clip=smoothstep(.004,.171,min(box.x,min(box.y,box.z)));
	float depth=smoothstep(-.139,.796,s+.466*turbulence_y)*clip;
	float exposure=cloud.r+.289*cloud.b+.36*draft.r-.229;
	float lighting=.273*p.y+.312*dot(p,beam)+.257*turbulence_y-.156*depth+.651*exposure;
	return vec2(depth,lighting);
}

void fragment(){
	vec3 delta=eye-face;
	float reach=length(delta);
	vec3 toward=delta/max(.0001,reach);
	vec3 far_face=mix(vec3(-1.,-.99,-.931),vec3(1.,1.07,.931),step(vec3(.0),toward));
	vec3 span=abs(far_face-face)/max(vec3(.00001),abs(toward));
	float chord=min(reach,min(span.x,min(span.y,span.z)));
	float length_step=chord*.25;
	vec3 increment=toward*length_step;
	vec3 origin=face+increment*.5;
	vec2 drift=TIME*((bank_type==2 || bank_type==3)?vec2(.009,-.117):vec2(.017,-.009));
	float lod=clamp(log2(max(.001,173.*length(fwidth(face)))),.0,3.);
	float range=length((MODEL_MATRIX*vec4(delta,0.)).xyz);
	float fade=smoothstep(.287,3.813,range);
	float extinction=bank_type==1?3.21:(bank_type==4?2.671:(bank_type==0?1.92:1.239));
	float shade=.0;
	float opacity=.0;
	for(int i=0;i<4;i++){
		vec2 atom=column(origin+increment*float(i),drift,lod);
		float scatter=1.-exp(-atom.x*length_step*extinction);
		shade=mix(shade,atom.y,scatter);
		opacity=mix(opacity,1.,scatter);
	}
	float exposure=smoothstep(-.647,.752,shade/max(.001,opacity));
	vec3 dark=mix(vec3(.39,.493,.631),vec3(.142,.146,.249),evening);
	vec3 light=mix(vec3(.991,.966,.922),vec3(.839,.536,.489),evening);
	if(bank_type==1){
		dark*=vec3(.537,.54,.604);
		light*=vec3(.906,.853,.827);
	}else if(bank_type==2){
		dark=vec3(.213,.207,.251);
		light=vec3(.559,.54,.58);
	}else if(bank_type==3){
		dark=vec3(.731,.776,.827);
		light=vec3(.997,.977,.967);
	}else if(bank_type==4){
		dark*=.769;
		light=vec3(.978,.947,.864);
	}
	float rim=(1.-opacity)*smoothstep(-.617,.314,-dot(toward,beam));
	ALBEDO=mix(dark,light,exposure)+vec3(.177,.146,.112)*rim;
	ALPHA=opacity*fade;
}
