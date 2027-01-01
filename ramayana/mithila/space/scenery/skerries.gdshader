shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://mithila/space/scenery/sea.gdshaderinc"

uniform sampler2D mineral : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D branches : source_color, filter_linear_mipmap, repeat_disable;
uniform float sea_level = 184.;
uniform vec2 wave = vec2(0.,1.);
varying vec3 place;
varying vec3 bedrock;
varying vec3 view;
varying vec3 slope;
varying flat int coat;

void vertex(){
	coat=int(floor(COLOR.a*(255./16.)));
	if(coat==5 || coat==8 || coat==12){
		float gust=clock*1.627+1.37*VERTEX.x+1.263*VERTEX.z+MODEL_MATRIX[3].x*.91;
		float tip=coat==5?UV.y:1.-fract(UV.y*4.);
		if(coat==12)tip=.863;
		VERTEX.x+=.118*tip*tip*sin(gust);
		VERTEX.y+=.063*tip*cos(gust*.811);
	}
	slope=MODEL_NORMAL_MATRIX*NORMAL;
	bedrock=mat3(MODEL_MATRIX)*VERTEX;
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	place=vec3(p.x,p.y-sea_level,p.z);
	view=CAMERA_POSITION_WORLD-p;
}

void fragment(){
	vec3 n=normalize(slope);
	if(dot(n,view)<.0)n=-n;
	vec3 sun=normalize(vec3(-.47,mix(.89,.32,evening),.771));
	vec3 pigment=COLOR.rgb;
	vec2 uv=abs(n.y)>.65?bedrock.xz:(abs(n.x)>abs(n.z)?bedrock.zy:bedrock.xy);
	float salt=texture(mineral,uv*.217).r-.476;
	float grain=texture(foam_map,uv*.267).g-.439;
	float above=place.y-wave.x;
	if(above<1.34){
		vec3 gradient;
		above-=wave.y*tide_at(place.xz-vec2(0.,distance_run),gradient);
	}
	if(coat==0 || coat==2 || coat==11){
		// Offset the salt seam by the prevailing dip. The upper corners of
		// a joint catch sunlight while its underside remains damp.
		vec2 plane=uv+vec2(.137,-.291)*bedrock.y;
		vec3 chips=texture(mineral,.534*plane+grain*.441).rgb;
		vec3 moss=texture(foam_map,.112*plane+chips.r*.274).rgb;
		float bed=bedrock.y*1.317+.117*bedrock.x-.146*bedrock.z;
		bed+=2.721*grain+.528*salt+.731*cos(.213*bedrock.x+.157*bedrock.z);
		float cut=abs(fract(bed)-.5);
		float ridge=1.-smoothstep(.016,.211+fwidth(bed),cut);
		ridge*=1.-smoothstep(.214,.733,fwidth(bed));
		float split=moss.g*1.74+chips.r*.632+grain*.726-.817;
		float wet=smoothstep(-.081,.307,split);
		float fern=smoothstep(.191,.683,n.y+.987*grain+1.39*(moss.g-.437)-.187*salt);
		float grass=coat==2?.697:fern*wet*smoothstep(.073,1.73,above);
		pigment=mix(pigment,pigment*vec3(.563,.814,.357),grass);
		pigment*=.843+1.671*grain+salt*.943+.639*split-.217*ridge;
		pigment+=vec3(.091,.068,.041)*smoothstep(.19,.37,split+grain);
		n=normalize(n+vec3(grain+chips.g-.463,salt*.717+.181,moss.g-.431)*.632);
	}else if(coat==12){
		// Fluted trumpets in the shade of the planting bed.
		pigment*=1.113+.379*grain;
		n=normalize(n+vec3(.0,.972,.0));
	}else if(coat==8){
		vec4 leaves=texture(branches,UV);
		if(leaves.a<.316)discard;
		pigment=leaves.rgb*vec3(.761,.792,.806)*(.543+1.07*pigment);
		n=normalize(n+vec3(.0,1.38,.0));
	}else if(coat==5){
		// The raised leaf rib is geometry. Branches divide into smaller
		// paired leaflets, fading into the full frond at a distance.
		float radial=abs(UV.x);
		float axis=UV.y-.117*radial;
		float aa=fwidth(axis);
		float reach=1.-smoothstep(.021,.133,aa);
		float tip=.959-.166*UV.y+.377*grain;
		float teeth=fract(axis*12.+.127*sin(34.72*axis));
		float gaps=(1.-smoothstep(.0,.252,teeth))*reach;
		if(radial>tip-.633*gaps)discard;
		float spine=1.-smoothstep(.0,.138+aa,radial);
		pigment*=.837+.238*teeth*reach+.326*spine+.711*grain;
		n=normalize(n+vec3(.0,.671,.0));
	}else if(coat==4){
		float ring=abs(fract(7.229*place.y+2.91*salt+grain)-.5);
		float band=(1.-smoothstep(.0,.137,ring))*(1.-smoothstep(.11,.93,fwidth(ring)));
		pigment*=.976+1.211*grain+.618*salt-.214*band;
	}else{
		pigment*=1.036+1.739*grain+.438*salt;
	}
	float direct=smoothstep(-.536,.816,dot(n,sun));
	vec3 warm=mix(vec3(.419,.507,.623),vec3(1.193,1.134,.893),direct);
	vec3 cool=mix(vec3(.161,.237,.349),vec3(.589,.487,.533),direct);
	vec3 lit=pigment*mix(warm,cool,evening);
	float near_water=1.-smoothstep(.073,.887,above+.472*salt);
	lit*=1.-.412*near_water;
	float d=length(view);
	vec3 air=sea_air(evening,-normalize(view).xz);
	if(near_water>.0){
		float spray=texture(foam_map,place.xz*.463+.024*clock).g-.357;
		float reach=above-.051+.47*salt+.93*grain+.741*spray;
		float lace=1.-smoothstep(.016,.241,abs(reach));
		vec3 spume=mix(vec3(.817,.951,.917),vec3(.479,.492,.636),evening);
		lit=mix(lit,spume,lace*(.222+.53*smoothstep(-.01,.18,spray)));
	}
	float haze=.046+.571*smoothstep(20.,96.,d);
	vec3 colour=mix(lit,air,haze);
	if(near_water>.0 && d>42.){
		vec3 remote=distant_sea(place.xz+view.xz,place.y+view.y-wave.x,-normalize(view),evening,clock,distance_run);
		colour=mix(colour,remote,.774*near_water*smoothstep(42.,92.,d));
	}
	ALBEDO=colour;
}
