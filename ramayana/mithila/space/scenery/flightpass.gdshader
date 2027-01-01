shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

uniform sampler2D mineral : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D soil : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D water : filter_linear_mipmap, repeat_enable;
uniform float evening=.0;
uniform float along=.0;
uniform float clock=.0;
uniform bool snow=false;
uniform bool vein=false;
uniform bool distant=false;
uniform bool channel=false;
varying vec3 p;
varying vec3 normal;
varying vec3 eye;
varying flat int layer;

void vertex(){
	layer=int(floor(COLOR.a*(255./16.)));
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-vec3(.0,184.,along);
	// Shape the ice line as a function of distance along the entire route.
	// Endpoints shared between adjacent panels see the same displacement.
	if(!distant && !channel){
		float height=smoothstep(3.61,24.,p.y);
		float thrust=2.436*sin(p.z*.094+p.x*.132)+1.91*cos(p.z*.187-p.x*.241);
		float lift=height*thrust;
		// Settle the last moving rock into the foot of the fixed massif.
		// A distant silhouette must not pop up each time a new leg starts.
		lift-=smoothstep(39.,60.,-p.z-along)*max(.0,p.y+lift-2.1);
		p.y+=lift;
		VERTEX.y+=lift/length(MODEL_MATRIX[1].xyz);
	}
	eye=CAMERA_POSITION_WORLD-p-vec3(.0,184.,along);
	normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

vec3 stream(vec2 pos,vec3 v,vec2 uv){
	float drift=(snow || vein) ? .0 : 1.473*clock;
	mat2 turn=mat2(vec2(.633,.774),vec2(-.774,.633));
	vec3 a=texture(water,(pos-vec2(.0,drift*.783))/12.471).rgb-.5;
	vec3 b=texture(water,turn*(pos-vec2(-.214,drift)+a.xy*.537)/6.213).rgb-.5;
	vec3 c=texture(water,(pos-vec2(.11,drift*1.216)+b.xy*.214)/2.41).rgb-.5;
	float roll=a.z+.474*b.y;
	float rib=b.z+.42*c.x;
	float grit=c.z*.616;
	float ripple=clamp(a.x*2.64+b.y*1.934+c.x*1.273,-1.,1.);
	float edge=smoothstep(.211,.428,abs(uv.x-.5)+.46*roll+.038*ripple);
	if(vein){
		float fissure=1.-smoothstep(.076,.347,abs(roll*2.471+rib+grit*.83));
		vec3 gold=mix(vec3(.631,.395,.181),vec3(1.,.831,.451),fissure*.773+.128*ripple);
		return gold*(.964+.486*rib+grit-.18*edge);
	}
	if(snow){
		float ice=smoothstep(-.29,.46,roll*1.372+grit+.414*edge+.128*ripple);
		return mix(vec3(.231,.415,.551),vec3(.749,.881,.987),ice)*(.886+grit+.416*rib);
	}
	float shine=pow(clamp(1.-v.y+.163*ripple,.0,1.),3.);
	float foam=smoothstep(.146,.598,.754*roll+rib+grit+.116*ripple+.297*edge);
	vec3 body=mix(vec3(.021,.257,.289),vec3(.159,.546,.584),.68+.219*ripple+grit);
	return mix(body,vec3(.838,.963,.981),min(.931,.786*foam+.322*shine));
}

void fragment(){
	vec3 n=normalize(normal);
	vec3 v=normalize(eye);
	vec3 key=normalize(vec3(-.69,.563,.431));
	vec3 base=COLOR.rgb;
	float d=length(eye);
	float slope=clamp(n.y,.0,1.);
	float dust=.0;
	float snowline=sin(p.z*.137+p.x*.217)+.617*cos(p.z*.419-p.x*.081);
	float frost=smoothstep(6.139,16.473,p.y+snowline*3.612+(snow?16.614:.0));
	if(channel){
		base=stream(p.xz,v,UV);
	}else if(layer==3){
		// Snow trapped on the upper shelves of the cedars.
		float bud=smoothstep(.471,.583,base.b);
		base=mix(mix(base,vec3(.183,.287,.209),bud),base,frost);
	}else{
		vec3 weight=n*n;
		vec3 q=p*vec3(.202,.319,.202);
		vec2 line=vec2(.618*q.x-.571*q.z,q.y+.46*q.x+.231*q.z);
		float rock=texture(mineral,q.xz).g*weight.y+texture(mineral,q.xy).g*weight.z
			+texture(mineral,q.yz).g*weight.x;
		float silt=texture(soil,q.xz*.519+.416*line).g;
		float cut=texture(grain,line*vec2(.371,.389)+silt*.403).g;
		vec3 wash=texture(water,q.xz*.254+.174*line).rgb-.5;
		dust=clamp((silt-.431)*1.924+(cut-.356)*.927+(rock-.508)*1.973+.519*wash.g,-.412,.437);
		float fault=sin(4.731*line.y-.632*q.z+cut*13.912+rock*6.718+9.849*wash.z);
		float crack=1.-smoothstep(.148,.339,cut+.238*fault+.12*dust);
		float white=smoothstep(.479,.818,min(base.g,base.b));
		float bright=smoothstep(.091,.336,base.r-base.b);
		float cap=smoothstep(.289,.821,slope+white*.431+.731*dust+.361*wash.b+.054*fault)*frost;
		float moss=smoothstep(.217,.803,slope+1.413*dust-.37*crack+wash.r-.31)*(1.-frost);
		vec3 slate=mix(vec3(.364,.343,.387),base,.441-.268*white);
		slate*=.997+.061*fault-.218*crack;
		slate=mix(slate,mix(vec3(.143,.239,.139),vec3(.397,.491,.226),slope),moss*.917);
		if(vein){
			float ore=smoothstep(.815,1.121,fault+.516*bright+.186*dust+wash.y);
			slate+=vec3(.324,.173,.029)*ore;
		}
		vec3 ice=mix(vec3(.461,.713,.841),vec3(.962,.978,1.),slope);
		base=mix(slate,ice,cap)*(1.+dust*(1.137-.624*cap));
	}
	float diffuse=smoothstep(-.193,.933,dot(n,key)+.48*dust);
	vec3 sun=mix(vec3(1.384,1.234,1.127),vec3(1.087,.855,.833),evening);
	vec3 shade=mix(vec3(.629,.773,.914),vec3(.467,.543,.761),evening);
	vec3 lit=base*mix(shade,sun,diffuse);
	float gap=pow(max(.0,dot(n,normalize(v+key))),24.);
	lit+=vec3(.83,.929,1.)*(channel?.21:.107*frost)*gap;
	vec3 horizon=mix(vec3(.694,.799,.786),vec3(.362,.259,.402),evening);
	vec3 mist=mix(vec3(.627,.745,.779),vec3(.287,.304,.469),evening);
	float haze=smoothstep(5.,61.,d);
	float low=1.-smoothstep(1.2,9.41,p.y);
	float veil=distant?.713:.728;
	vec3 near=mix(lit,mist,min(.893,haze*veil+.179*low));
	ALBEDO=mix(near,horizon,smoothstep(distant?62.:45.,distant?91.:67.,d));
}
