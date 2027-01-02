shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://mithila/space/scenery/sea.gdshaderinc"

uniform sampler2D grit : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D wood : source_color, filter_linear_mipmap, repeat_enable;
uniform float origin_z = 0.;
uniform bool scorched = false;
uniform bool moving_ground = false;
uniform bool bank = false;
uniform float crossing_z = -1.;
uniform bool breached = false;
varying flat int pigment;
varying vec3 local;
varying vec3 sight;
varying vec3 slope;
varying vec2 march;
varying float crest;
varying vec3 footprint;

void vertex(){
	pigment=int(floor(COLOR.a*(255./16.)));
	local=VERTEX;
	slope=MODEL_NORMAL_MATRIX*NORMAL;
	crest=0.;
	footprint=vec3(0.);
	if(moving_ground){
		// The affine part of each transform joins its two ends exactly.
		// A small quadratic correction fits the bend at the midpoint too.
		float u=VERTEX.z*.25;
		VERTEX.x+=(INSTANCE_CUSTOM.x-.5)*(1.-u*u);
		footprint=vec3(local.x-INSTANCE_CUSTOM.y*20.,local.z-4.*INSTANCE_CUSTOM.z+2.,INSTANCE_CUSTOM.w);
		float z=(MODEL_MATRIX*vec4(VERTEX,1.)).z-origin_z-distance_run;
		march=vec2(local.x,z);
		if(bank && pigment==0){
			VERTEX.y=mix(VERTEX.y,.021,smoothstep(10.29,11.72,-local.x));
		} else if(pigment==2){
			vec3 tangent;
			crest=tide_at(march,tangent);
			float depth=smoothstep(11.66,15.26,-local.x);
			slope=mix(vec3(0.,1.,0.),tangent,depth);
			float swash=sin(z*1.317+clock*1.68)*.067+.104*crest;
			float sand=smoothstep(10.63+swash,11.52+swash,-local.x);
			VERTEX.y=mix(.011+.127*sand,.238+crest*.312,depth);
		}
	} else {
		march=local.xz;
		if(pigment==10){
			float height=max(.0,VERTEX.y-1.511);
			float t=TIME*6.177+MODEL_MATRIX[3].z*.129;
			VERTEX.x+=height*(.173*sin(t)+.119*cos(t*1.381));
			VERTEX.y+=height*.146*sin(t*1.378);
		}
	}
	sight=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float band(float p,float w){
	float fine=fwidth(p);
	return (1.-smoothstep(.51*w,w+fine,abs(p)))*(1.-smoothstep(1.4*w,4.6*w,fine));
}

void fragment(){
	float depth=length(sight);
	vec3 eye=normalize(sight);
	vec3 n=normalize(slope);
	if(dot(n,eye)<.0)n=-n;
	vec3 key=normalize(vec3(-.437,mix(.821,.317,evening),.667));
	float sun=smoothstep(-.53,.991,dot(n,key));
	vec3 light=mix(vec3(.483,.543,.68),vec3(1.16,1.071,.931),sun);
	light=mix(light,mix(vec3(.173,.204,.333),vec3(.513,.446,.53),sun),evening);
	vec3 colour=COLOR.rgb*light;
	if(pigment==0 || pigment==1){
		vec3 chip=texture(foam_map,march*vec2(.239,.258)).rgb;
		float grain=texture(grit,march*.053+chip.rb*.037).g;
		float pebble=texture(grit,march*.912).r;
		float stain=texture(foam_map,march*.113+vec2(.247,.316)).g-.374;
		float grit_mix=.457+dot(chip,vec3(.337,.597,.406))+.873*(pebble-.462)+.684*stain;
		float x=abs(local.x);
		vec3 clay=colour*(grit_mix*(.493+.938*grain));
		vec3 ash=clay*vec3(.366,.451,.636);
		float margin=smoothstep(5.726,13.3,x+2.781*(grain-.371));
		float burnt=(scorched?.231+.468*margin:.216*margin)+.23*smoothstep(-.24,.22,stain);
		colour=mix(clay,ash,burnt);
		if(pigment==0){
			// Six shallow ruts match the moulded channels in RunEarth.
			float furrow=abs(mod(local.x+2.109,4.218)-2.109)-.871;
			float track=furrow+.18*(grain-.49)-.126*stain;
			float cut=band(track,.198)*(1.-smoothstep(5.69,6.276,x));
			float dust=band(abs(track)-.211,.097)*(1.-smoothstep(5.69,6.593,x));
			float shoulder=band(x-6.709+.12*(pebble-.4),.127);
			float wear=.371+.623*smoothstep(-.13,.19,stain-.27*grain+.284*chip.r);
			// The edges break into low patches of churned clay, clear
			// of the opening between each pair of pale gate posts.
			float sides=smoothstep(6.393,9.114,x+.49*grain);
			float patches=smoothstep(.151,.623,pebble*.296+grain*.391+stain);
			colour*=1.-.348*cut*wear+.139*dust*wear;
			colour=mix(colour,vec3(.879,.668,.384)*light*(.482+.781*grain),shoulder*.773*wear);
			colour*=1.-sides*(.109+.287*patches);
			if(bank)colour*=1.-.414*smoothstep(9.587,11.65,-local.x+grain*.48);
			if(crossing_z>=0.){
				// Same period and longitudinal coordinate as the moving spans.
				float dz=abs(mod(march.y-crossing_z+48.+3.67,96.)-48.);
				float cast=1.-smoothstep(1.44,2.82,dz+grain*.24);
				if(breached)cast*=1.-smoothstep(-4.27,-1.67,local.x);
				colour*=1.-.241*cast;
			}
		} else {
			float cast=1.-smoothstep(footprint.z*.561,footprint.z+.113,length(footprint.xy*vec2(.321,.29)));
			colour*=1.-cast*.423;
		}
	} else if(pigment==2){
		colour=water_surface(march,sight,slope,crest,march);
		float froth=texture(foam_map,march*vec2(.43,.32)+clock*vec2(.13,.085)).r;
		float breaker=1.-smoothstep(11.29,13.011,-local.x+.182*sin(march.y*1.591+clock)+1.443*(froth-.47));
		float banked=1.-smoothstep(17.,22.,abs(-local.x-30.));
		float quay_z=mod(march.y-12.+24.,48.)-24.;
		float reflection=1.-smoothstep(2.4,5.78,abs(quay_z)+1.83*(froth-.43));
		colour*=1.-.313*banked*smoothstep(29.,35.,-local.x);
		colour=mix(colour,vec3(.191,.126,.11)*light,.471*reflection*smoothstep(14.,28.,-local.x+crest));
		colour=mix(colour,vec3(.773,.851,.901)*light,breaker*(.373+.673*froth));
	} else if(pigment==3){
		colour*=texture(wood,UV*vec2(.414,.219)).rgb*1.718;
	} else if(pigment==4 || pigment==5){
		float shine=pow(max(0.,dot(n,normalize(eye+key))),19.);
		colour*=.754+.68*texture(grit,UV*.486).g;
		colour+=vec3(.734,.498,.183)*(.411*shine+.089*sun);
	} else if(pigment==6){
		// Red crossed timbers, ivory posts and the next lane's arrow are
		// game signals. Hold their contrast against the dusk and ash.
		colour=mix(colour,vec3(.914,.183,.069),.527);
	} else if(pigment==7){
		colour*=.591+.71*texture(grit,local.xy+local.zy*.791).r;
	} else if(pigment==8){
		colour=vec3(1.,.721,.237)*(.84+.151*sun);
	} else if(pigment==9){
		colour=mix(colour,vec3(1.,.885,.61),.714);
	} else if(pigment==10){
		colour=mix(vec3(1.25,1.1,.671),vec3(1.19,.389,.081),smoothstep(1.691,1.927,local.y));
	} else if(pigment==12){
		colour*=.389+texture(grit,UV*.711).r;
	}
	vec3 air=mix(vec3(.741,.718,.649),vec3(.194,.19,.262),evening);
	float haze=.513*smoothstep(23.,89.,depth);
	if(pigment>=6 && pigment!=7)haze*=.227;
	ALBEDO=mix(colour,air,haze);
}
