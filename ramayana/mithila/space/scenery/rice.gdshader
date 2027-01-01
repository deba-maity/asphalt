shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D soil : filter_linear_mipmap, repeat_enable;
uniform sampler2D breeze : filter_linear_mipmap, repeat_enable;
uniform float dusk = 0.;
uniform float clock = 0.;
varying flat int crop;
varying vec3 place;
varying vec3 normal;
varying vec3 eye;
varying float phase;

void vertex(){
	crop=int(floor(COLOR.a*(255./16.)));
	place=VERTEX;
	phase=.0;
	if(crop>=3 && crop<=5){
		float wind=dot(place.xz,vec2(.771,.427));
		phase=sin(wind-clock*1.741)+.39*sin(1.663*wind-2.63*clock);
		float sway=UV.y*UV.y;
		VERTEX.xz+=vec2(.103,.054)*phase*sway;
		VERTEX.y-=.014*phase*phase*sway;
	}
	normal=MODEL_NORMAL_MATRIX*NORMAL;
	eye=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
	vec2 p=place.xz;
	vec3 n=normalize(normal);
	vec3 view=normalize(eye);
	if(dot(n,view)<.0)n=-n;
	vec3 sun=normalize(vec3(-.364,.756,.576));
	float rough=texture(soil,p*.756).g-.437;
	float stain=texture(soil,p*.174).r-.633;
	vec3 colour=COLOR.rgb;
	float strength=.867;
	if(crop==2){
		// Patches of open water show between root clumps and the raised
		// bank. The lattice of stalks breaks up reflected sunlight.
		vec2 warp=texture(breeze,p*.413+vec2(.014,-.031)*clock).rg-.5;
		vec2 eddy=texture(breeze,p.yx*.83+.176*warp-clock*.037).rg-.5;
		vec3 ripple=normalize(vec3(warp.x+eddy.y,1.437,warp.y-eddy.x));
		float sky=pow(1.-clamp(dot(ripple,view),.0,1.),2.427);
		float sparkle=pow(max(.0,dot(normalize(view+sun),ripple)),101.);
		colour=mix(colour,vec3(.591,.768,.714),.24+.431*sky);
		colour+=vec3(.633,.591,.454)*sparkle;
		colour*=.894+1.243*stain+1.491*rough;
	}else if(crop>=3 && crop<=5){
		float sway=phase*.071+.181*abs(dot(n,sun));
		float ripe=smoothstep(.491,.843,colour.r);
		vec3 shoot=mix(vec3(.201,.307,.091),vec3(.478,.397,.138),ripe);
		colour=mix(shoot,colour,smoothstep(.0,.741,UV.y));
		colour*=.814+1.172*rough+1.219*stain+sway;
		colour*=.629+.462*UV.y;
		if(crop==5){
			float kernel=cos(UV.y*406.+.591);
			colour*=1.026+.146*kernel;
		}
		strength=.697+.33*UV.y;
	}else{
		float cleft=texture(soil,vec2(.321*p.x,.829*p.y)+.14*stain).g-.437;
		colour*=.921+1.36*rough+1.584*stain+1.276*cleft;
		strength=.501+.476*smoothstep(-.296,.891,dot(n,sun));
	}
	vec3 light=mix(vec3(.971,1.041,.917),vec3(.57,.503,.537),dusk);
	vec3 air=mix(vec3(.687,.799,.781),vec3(.379,.341,.454),dusk);
	ALBEDO=mix(colour*light*strength,air,.636*smoothstep(28.,102.,length(eye)));
}
