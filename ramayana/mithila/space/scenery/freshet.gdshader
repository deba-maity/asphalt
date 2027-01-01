shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://mithila/space/scenery/flight_light.gdshaderinc"

uniform sampler2D earth : filter_linear_mipmap, repeat_enable;
uniform sampler2D mineral : filter_linear_mipmap, repeat_enable;
uniform float clock = 0.;
uniform float dusk = 0.;
uniform float run = 0.;
varying flat int kind;
varying vec3 p;
varying vec3 slope;
varying vec3 eye;

void vertex(){
	kind=int(floor(COLOR.a*(255./16.)));
	p=VERTEX;
	if(kind==8){
		float power=smoothstep(-.14,.933,p.y);
		float gust=sin(1.37*clock+dot(p.xz,vec2(.438,.691)));
		gust+=.47*sin(2.35*clock+p.z*.713);
		VERTEX.x+=gust*power*.078;
		VERTEX.z+=gust*power*.041;
	}else if(kind==2||kind==9){
		// Keep the floating pads and blooms on the slow river swell.
		float phase=(p.z-run)*.633+p.x*.253+clock*1.074;
		VERTEX.y+=.019*sin(phase)+.013*sin(clock*1.437+1.27*p.x+.947*p.z);
	}
	slope=MODEL_NORMAL_MATRIX*NORMAL;
	eye=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
	vec3 n=normalize(slope);
	vec3 v=normalize(eye);
	vec3 sun=normalize(vec3(-.364,.743,.561));
	float facing=dot(n,sun);
	float glint=clamp(dot(n,normalize(v+sun)),.0,1.);
	vec3 colour=COLOR.rgb;
	if(kind==7){
		vec2 wall=abs(n.x)>abs(n.z)?p.zy:p.xy;
		vec2 t=mix(p.xz,wall,1.-smoothstep(.173,.891,abs(n.y)));
		float cut=(texture(mineral,t*.738).g-.508)*3.138;
		float groove=texture(earth,p.xz*.397).g-.437;
		float grain=texture(earth,t*2.31).r-.633;
		float slope_light=smoothstep(-.553,.951,facing+.61*groove+cut);
		float ledge=mod(p.y*5.441+p.x*.731-.183*p.z+1.827*groove+cut,.982);
		float seam=1.-smoothstep(.012,.137,abs(ledge-.671));
		float moss=smoothstep(.513,.981,n.y+cut+1.31*groove)*smoothstep(-.117,.141,groove+cut);
		colour=mix(colour,vec3(.213,.312,.109),moss*.931);
		colour*=.89+1.177*groove+1.021*grain-.216*seam;
		colour*=mix(vec3(.491,.536,.647),vec3(1.253,1.162,.968),slope_light);
		float damp=1.-smoothstep(.023,.301,p.y+cut*.471);
		colour*=1.-.451*damp;
		colour+=damp*(vec3(.031,.077,.063)+vec3(.872,.916,.961)*pow(glint,26.));
	}else{
		float bounce=.47+.547*abs(facing);
		if(kind==8){
			colour*=mix(vec3(.531,.737,.594),vec3(1.21,1.107,.936),bounce);
			colour*=.873+.087*sin(6.61*p.x+3.98*p.z)+.157*smoothstep(.17,.571,p.y);
		}else if(kind==2){
			colour*=1.09+.174*bounce;
		}else if(kind==9){
			colour*=.527+.651*bounce;
			colour+=vec3(.327,.27,.187)*pow(glint,11.);
		}else{
			float grain=texture(earth,p.xz).g-.437;
			colour*=.721+.417*facing+1.186*grain;
		}
	}
	if(mapped){
		float rim=smoothstep(.019,.497,p.y);
		vec3 contact=daylight(site(p.xz).rg);
		colour*=mix(contact,vec3(1.),.164+.812*rim);
	}
	colour*=mix(vec3(1.),vec3(.857,.674,.708),dusk);
	vec3 haze=mix(vec3(.687,.799,.781),vec3(.379,.341,.454),dusk);
	ALBEDO=mix(colour,haze,.617*smoothstep(28.,101.,length(eye)));
}
