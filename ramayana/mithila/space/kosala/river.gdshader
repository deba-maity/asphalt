shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://mithila/space/skylight.gdshaderinc"
#include "res://mithila/space/weather.gdshaderinc"
#include "res://mithila/space/promise/river_view.gdshaderinc"
#include "res://mithila/space/promise/air.gdshaderinc"
uniform sampler2D hills : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D swell : filter_linear_mipmap, repeat_enable;
uniform sampler2D cover_map : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform vec2 banks=vec2(-5.,5.);
uniform float dusk=0.;
uniform float clock=0.;
uniform float flow=1.;
uniform bool confluence=false;
uniform bool ford=false;
uniform bool extended=false;
uniform bool wilderness=false;
uniform vec4 rings=vec4(0.);
uniform vec4 vessel=vec4(0.,-100.,1.,0.);
uniform vec4 extent=vec4(0.,.0,.0,.0);
varying vec3 waterline;
varying vec2 shore_dist;

void vertex(){
	waterline=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	shore_dist=vec2(waterline.z-banks.x,banks.y-waterline.z);
	float shield=smoothstep(.3,2.35,min(shore_dist.x,shore_dist.y));
	float tide=.64*sin(waterline.z*.991+waterline.x*.583+clock*1.542)+.32*sin(waterline.z*.539-waterline.x*.44+clock*.732);
	VERTEX.y+=tide*.022*shield;
	if(extended && abs(waterline.x)>53.){
		// Match the narrowing water beyond the last navigable shoal.
		// The main channel and both extensions share these edge vertices.
		float x=abs(waterline.x)-72.;
		float turn=smoothstep(17.,74.,x);
		float scale=(banks.y-banks.x)/36.;
		vec2 side=vec2(-1.,1.);
		vec2 reach=16.11+1.31*cos(.179*x+.41*side)+.71*sin(.62*x);
		reach=min(vec2(17.29),reach-vec2(12.5,30.4)*turn);
		float z=sign(waterline.x)*(waterline.z-.5*(banks.x+banks.y));
		vec2 curve=reach*scale-side*z;
		if(waterline.x<.0)curve=curve.yx;
		float cape=(1.-smoothstep(3.,12.,abs(x+3.16)))*min(6.,8.97*scale);
		shore_dist=mix(shore_dist-vec2(cape),curve,smoothstep(-.2,7.3,x));
	}
}

// Amber streaks from the four Tamasa oil lamps. A shallow wake can break
// the narrow reflected column, while contact light stays at the post.
float oil_light(vec2 p,vec3 eye,vec2 wave,float z,float side){
	vec2 at=vec2(25.45+.25*z+side*6.823,z);
	float height=1.74*(1.03+.093*sin(z*.737+side*1.25))+.18;
	vec2 ray=at-p;
	float across=dot(ray,vec2(eye.z,-eye.x))+.81*wave.x;
	float along=dot(ray,eye.xz)+height/max(.081,eye.y)+wave.y*2.37;
	float focus=exp(-9.6*across*across-.29*along*along);
	float pool=exp(-.618*dot(ray,ray));
	return .172*pool+focus*(.616+.233*cos(12.76*wave.x+z*2.39+clock*4.13));
}

void fragment(){
	// Smooth swells and finer cross waves travel at different speeds.
	vec2 p=waterline.xz;
	float t=clock*flow;
	vec3 a=texture(swell,(p+vec2(-t*.48,t*.128))/19.67).rgb-.5;
	mat2 offset=mat2(vec2(.87758,.47942),vec2(-.47942,.87758));
	vec3 b=texture(swell,offset*(p+vec2(-.213*t,.118*t)+a.xy*.068)/7.8).rgb-.5;
	vec3 c=texture(swell,offset*(p+vec2(-.667*t,-.084*t)+b.xy*.032)/3.29).rgb-.5;
	vec2 slope=a.xy*.129+b.xy*.078+c.xy*.064;
	float warp=a.z+b.z*.57+c.z*.32;
	float shore=min(shore_dist.x,shore_dist.y);
	float bank=shore+.49*warp+.237*sin(p.x*1.113+.12*t);
	if(confluence){
		// In the diagonal frame of SangamSpit, the two sediment banks
		// narrow at different rates before they meet in open water.
		vec2 d=p-vec2(-.21,-68.17);
		float x=dot(d,vec2(.6622,.7493));
		float along=dot(d,vec2(.7493,-.6622));
		float u=clamp(along/21.,.0,1.);
		float width=pow(u,.76)*(5.77+1.12*sin(5.417*u+sign(x)*1.62));
		float rim=abs(x)-.94*width-.063+.322*warp;
		bank=min(bank,length(vec2(max(.0,rim),min(.0,along))));
	}
	float deep=smoothstep(.41,6.76,bank);
	float ripples=.0;
	float splash=.0;
	float shade=.0;
	if(rings.z>.001){
		vec2 delta=p-rings.xy;
		float r=length(delta);
		float ripple=sin(r*43.-clock*16.4);
		float impact=rings.z*(1.-smoothstep(.034,.493,r));
		slope+=delta*(impact*ripple*.103/max(r,.01));
		splash=impact*max(.0,ripple)*.93;
	}
	if(extent.x>.0){
		vec2 d=p-vessel.xy;
		float reach=abs(dot(d,vec2(vessel.w,-vessel.z)));
		float aft=-dot(d,vessel.zw);
		float width=extent.x;
		float length_m=extent.y;
		float move=extent.z;
		float width_at=width*(1.-.693*smoothstep(.4,1.16,abs(aft)/length_m));
		float depth=clamp(length_m+1.-abs(aft),0.,1.);
		shade=(1.-smoothstep(width_at-.07,width_at+1.17,reach))*depth;
		float back=clamp(aft/length_m,-1.,2.38);
		float cone=reach-width_at-.281*(back+1.)*length_m;
		float age=1.-smoothstep(length_m*.88,length_m+6.71,aft);
		float froth=(1.-smoothstep(.01,.782,abs(reach-width_at+.16*warp)))*depth;
		float zone=smoothstep(-length_m-.57,-length_m+.32,aft)*(1.-smoothstep(.0,2.1,abs(cone)))*age;
		ripples=sin(cone*13.729+warp*5.7-clock*2.831)*zone*move;
		slope+=ripples*.027;
		splash=clamp(froth+.84*zone,0.,1.)*smoothstep(.023,.341,warp+c.z*.5)*move;
	}
	vec3 eye=normalize(CAMERA_POSITION_WORLD-waterline);
	vec3 normal=normalize(vec3(slope.x,1.,slope.y));
	vec3 reflected=reflect(-eye,normal);
	vec3 sky=valley(hills,reflected,min(1.,dusk*1.59),wilderness,1.56);
	sky=weather(sky,reflected,min(1.,dusk*1.59),1.56,CAMERA_POSITION_WORLD.xz);
	// Project the reflected view onto the correct bank for this region.
	// Use the grove masks beyond its edge to estimate the mirrored trees.
	float sign_z=sign(reflected.z);
	float edge=sign_z>0.?banks.y:banks.x;
	float ray=abs(edge-p.y)/max(.079,abs(reflected.z));
	float top=ray*reflected.y;
	vec2 impact=vec2(p.x+ray*reflected.x,edge)+slope*min(49.,ray*3.71);
	vec2 side=vec2(reflected.x,sign_z);
	vec2 near_hit=impact+vec2(-1.08,1.562)+1.62*side;
	float cover=texture(cover_map,near_hit/192.+.5,.79).r;
	cover=max(cover,texture(cover_map,(near_hit+3.07*side)/192.+.5,1.2).r*.938);
	float wood=smoothstep(.143,.723,cover)*(1.-smoothstep(2.98,7.86,top+warp*.887));
	wood*=smoothstep(.09,.24,abs(reflected.z));
	vec3 trees=mix(vec3(.073,.135,.101),vec3(.197,.294,.166),a.z+.5);
	sky=mix(sky,trees*(1.-.44*dusk),.92*wood);
	sky=bank_reflection(sky,waterline,slope,1.);
	float angle=1.-clamp(dot(eye,normal),.0,1.);
	float fresnel=.127+.781*pow(angle,3.19);
	vec3 blue=mix(vec3(.046,.232,.208),vec3(.032,.161,.178),deep);
	// Shallow pools between the shoulders of the bank catch narrow
	// bands of reflected light. The dark navigable channel stays legible.
	float shelf=1.-smoothstep(.18,3.41,bank);
	float crest=.0;
	if(ford){
		// Shallow cart shelf and the split current at its shoulders. Follow
		// the centre and limits of the actual ford, including the turn.
		float cross_stream=p.x-25.45-clamp(p.y*.25,-1.56,1.56);
		float ford_width=abs(cross_stream)+.77*warp+.128*sin(p.y*2.3);
		float lane=1.-smoothstep(3.68,5.11,ford_width);
		float shoulder=1.-smoothstep(.071,1.02,abs(ford_width-5.628));
		shelf=max(shelf,lane*.551+.271*shoulder);
		crest=shoulder*smoothstep(-.18,.47,warp+b.x);
		fresnel*=1.-.36*lane;
	}
	float gravel=sin(2.27*p.x+.81*p.y+1.63*warp)*.17+.193*warp+.08*b.z;
	vec3 shallows=mix(vec3(.203,.309,.181),vec3(.496,.422,.243),.51+gravel);
	float rippled=abs(sin(13.4*bank-1.742*t+2.61*b.x+3.86*c.y));
	float caustic=(1.-smoothstep(.013,.21+fwidth(rippled),rippled))*smoothstep(-.11,.32,c.x);
	blue=mix(blue,shallows,.806*shelf);
	blue+=shelf*.137*caustic*vec3(1.,.889,.613);
	if(confluence){
		float seam=p.x+(p.y+69.)*1.175+3.47*sin(.183*p.y-.494*t)+4.56*warp;
		float sediment=smoothstep(-5.85,4.81,seam);
		blue=mix(blue*vec3(.59,.86,1.28),vec3(.45,.394,.219),sediment);
		fresnel*=.82;
	}
	blue*=1.-.52*dusk+.177*warp;
	vec3 water=mix(blue,sky,fresnel);
	water*=1.-.32*(1.-smoothstep(.016,1.63,bank))-.56*shade;
	vec3 sun=normalize(vec3(-.582,.291,.55));
	float highlight=pow(max(0.,dot(reflected,sun)),193.);
	highlight*=.73+.27*smoothstep(-.083,.21,b.x+c.y);
	float lip=1.-smoothstep(.0,.112,abs(bank-.769-.162*sin(clock*1.612+warp*2.7)));
	float foam=(.177*lip+.46*splash+.081*max(.0,ripples))*smoothstep(-.352,.217,b.z+c.z);
	foam+=.114*lip*smoothstep(-.17,.27,c.x+warp)+.53*crest;
	water+=foam*vec3(.733,.861,.778);
	if(ford && abs(p.x-25.45)<16.){
		vec2 shimmer=vec2(b.x+c.y,a.x+b.y);
		float lamplight=oil_light(p,eye,shimmer,3.76,1.)+oil_light(p,eye,shimmer,3.76,-1.)
			+oil_light(p,eye,shimmer,-3.93,1.)+oil_light(p,eye,shimmer,-3.93,-1.);
		water+=vec3(1.,.494,.153)*lamplight*(.361+.639*dusk);
	}
	water+=vec3(1.,.846,.556)*highlight*(.64-.297*dusk);
	// At a grazing angle the mirrored tree line lies behind the same
	// column of moist air as the exposed bank on the far side.
	float reach=length(waterline-CAMERA_POSITION_WORLD);
	float haze=woodland_fog(reach,.0);
	float towards=max(.0,dot(-eye,vec3(-.364,.743,.561)));
	vec3 air=woodland_light(min(1.,dusk*1.256),pow(towards,5.));
	ALBEDO=mix(water,air,.84*haze);
}
