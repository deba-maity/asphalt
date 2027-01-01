shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://mithila/space/promise/air.gdshaderinc"

// Shallow storm water. The wet frame and its reflection use the same
// local origin in floodwreck.py. No screen texture or second view.
uniform sampler2D swell : filter_linear_mipmap, repeat_enable;
uniform sampler2D mud : source_color, filter_linear_mipmap, repeat_enable;
uniform float late = .39;
uniform bool wreckage = false;
varying vec3 eye;
varying vec3 local;
varying vec2 bank;

void vertex(){
	vec3 place=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	eye=CAMERA_POSITION_WORLD-place;
	local=VERTEX;
	bank=place.xz;
}

vec2 strike(vec2 p,float age) {
	// An impact stays inside its own cell. Taper its radial normal
	// at the end of the ripple so changing the seed has no seam.
	vec2 q=floor(p);
	vec3 seed=fract(q.xyx*vec3(.131,.267,.617));
	seed+=dot(seed,seed.yzx+13.81);
	vec2 spot=fract((seed.xy+seed.zz)*seed.zy);
	float phase=fract(age+.833*spot.x+.517*spot.y);
	vec2 delta=fract(p)-.5-.312*(spot-.5);
	float radius=length(delta);
	float crest=radius-.317*phase;
	float ripple=sin(crest*95.)*(1.-smoothstep(.021,.119,abs(crest)));
	return ripple*(1.-smoothstep(.171,.913,phase))*delta/max(.08,radius);
}

float timber(vec3 p,vec3 ray){
	// Intersect the reflected ray with the two rafter planes.
	float depth=ray.z<.0?min(ray.z,-.034):max(ray.z,.034);
	vec2 t=(vec2(1.32,-1.419)-p.z)/depth;
	vec2 rail=p.xy+ray.xy*t.x;
	vec2 reed=p.xy+ray.xy*t.y;
	float side=max(abs(rail.x)-2.34,abs(rail.y-(1.513-.281*rail.x))-.087);
	float front=max(abs(abs(rail.x)-2.187)-.136,rail.y-(1.72-.31*rail.x));
	float board=max(abs(reed.x)-2.184,reed.y-(1.576-.116*reed.x));
	float peak=abs(reed.y-3.316+.496*abs(reed.x-.16))-.103;
	float cap=max(peak,abs(reed.x)-2.312);
	float a=1.-smoothstep(-.061,.093,min(front,side));
	float b=1.-smoothstep(-.061,.097,min(board,cap));
	return max(a*step(.0,t.x),b*step(.0,t.y));
}

void fragment(){
	vec3 v=normalize(eye);
	vec2 turn=vec2(.032,-.041)*TIME;
	vec2 swell1=texture(swell,bank*.471+turn).rg-.5;
	vec2 swell2=texture(swell,bank*.836-turn.yx).gr-.5;
	vec2 rings=strike(bank*2.11,TIME*.711)+strike(bank.yx*1.43+.61,TIME*.981).yx;
	vec2 tilt=.134*swell1+.073*swell2+.079*rings;
	vec3 n=normalize(vec3(tilt.x,1.,tilt.y));
	vec3 ray=reflect(-v,n);
	float glare=pow(clamp(1.-dot(v,n),.0,1.),3.);
	float margin=wreckage?length(UV):abs(UV.y*2.-1.);
	float shoal=smoothstep(.524,1.023,margin+tilt.x);
	vec3 silt=texture(mud,.391*bank+.091*tilt).rgb;
	vec3 bed=mix(vec3(.114,.171,.146),vec3(.331,.24,.122),shoal)*(.64+silt*.811);
	float pattern=cos(ray.x*9.171+swell1.x+local.z*.681);
	float canopy=smoothstep(.11,.84,pattern+.346*sin(2.897*bank.y));
	vec3 air=woodland_light(late,.014);
	vec3 sky=mix(air*.77,vec3(.14,.217,.169),.667*canopy);
	if(wreckage){
		float beam=timber(local,ray);
		sky=mix(sky,vec3(.119,.074,.046),beam);
		bed*=.657+.343*smoothstep(1.704,3.781,length(local.xz));
	}
	vec3 pigment=mix(bed,sky,.376+.414*glare-.221*shoal);
	float drop=smoothstep(.51,.994,dot(rings,vec2(.587,.813)));
	pigment+=vec3(.431,.489,.469)*drop;
	pigment=mix(pigment,air,woodland_fog(length(eye),.024));
	ALBEDO=OUTPUT_IS_SRGB?pigment:pow(pigment,vec3(2.2));
}
