shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// This material belongs to the elevated glacial stages. The horizon and
// the three signal peaks share the same light, snow line and valley haze.
uniform sampler2D mineral : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D faults : filter_linear_mipmap, repeat_enable;
uniform float dawn=.1;
uniform bool gorge=false;
varying vec3 stone;
varying vec3 eye;
varying vec3 normal;
varying flat int summit;

void vertex(){
	summit=int(floor(COLOR.a*(255./16.)));
	stone=VERTEX;
	normal=MODEL_NORMAL_MATRIX*NORMAL;
	eye=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float grain_at(vec2 pt){
	vec2 cell=floor(pt);
	vec2 t=fract(pt);
	t*=t*(3.-2.*t);
	vec4 phase=dot(cell,vec2(.181,.437))+vec4(.0,.181,.437,.618);
	vec4 v=fract(phase)*21.734;
	vec4 ramp=fract(v*(v+13.493)*(8.13+v));
	return mix(mix(ramp.x,ramp.y,t.x),mix(ramp.z,ramp.w,t.x),t.y);
}

void fragment(){
	vec3 v=normalize(eye);
	float range=length(eye);
	vec3 face=normalize(cross(dFdx(stone),dFdy(stone)));
	vec3 smooth_face=normalize(normal);
	face*=dot(face,v)<.0 ? -1. : 1.;
	smooth_face*=dot(smooth_face,v)<.0 ? -1. : 1.;
	vec3 n=normalize(mix(smooth_face,face,gorge?.614:.318));
	vec3 weights=abs(n*n);
	vec3 p=stone;
	p.y*=.841;
	// Vary the projection through steep walls and through the snow aprons.
	// A shared fault bends the successive bedding planes and divides the
	// upper snow into shelves instead of perfectly horizontal stripes.
	vec2 u=vec2(p.x+.391*p.z,p.y+.171*p.x);
	vec2 q=vec2(p.z+.417*p.x,p.y-.138*p.z);
	vec2 t=vec2(p.x,p.z)+.303*p.y;
	vec2 shear=texture(faults,(u+.311*q)*.0541).rg-.5;
	float run=texture(grain,(u+q*.311)*vec2(.152,.084)+.114*shear).g;
	vec3 grains=vec3(texture(mineral,q*.383+.123*shear).g,
		texture(mineral,t*.269+.119*shear).g,texture(mineral,u*.339+.123*shear).g);
	float grit=dot(grains,weights);
	vec2 detail=texture(faults,(q+u*.871)*.422+shear*.181).rg-.5;
	vec2 slope=vec2(.944*p.x+.689*p.z,.761*p.y+.349*p.z-.091*p.x);
	float plate=grain_at(slope*vec2(.371,.214));
	float split=grain_at(slope*vec2(.583,1.014)+.723*plate);
	float chip=grain_at(slope*vec2(2.57,1.44)+.641*split);
	float fault=.486*plate+.359*split+.155*chip-.511;
	float fall=.473*run+.524*grit+.396*detail.x+.317*shear.y+.79*fault;
	float seam=(1.-smoothstep(.019,.079,abs(fault+.123*shear.x)))*smoothstep(.194,.587,chip);
	float slip=clamp(.46*shear.y+.271*detail.x+.334*grit-.167+.277*fault,-.267,.261);
	vec3 rough=normalize(n+vec3(.291*detail.x+.247*fault,slip+.203*shear.x,
		.282*detail.y+.093*(chip-.5)));
	float copper=summit==1 ? 1. : .0;
	float summit_ice=summit==2 ? 1. : .0;
	float forest=summit==3 ? 1. : .0;
	float far_ridge=summit==4 ? 1. : .0;
	float fold=UV.y;
	float height=UV.x;
	float visibility=COLOR.r;
	float glaze=.0;
	if(summit==5){
		fold=.627+.347*UV.y;
		glaze=smoothstep(-.267,.57,UV.x);
		height=.1+.931*glaze;
	}
	if(gorge){
		fold=clamp(.46+.31*shear.y+.171*COLOR.b,.0,1.);
		height=(p.y+4.4)*.055;
		glaze=smoothstep(.084,.239,COLOR.b-COLOR.r);
		visibility=.689+.343*COLOR.b;
	}
	float wind=clamp(.137+.621*fold+.187*shear.x+.22*fall,.0,1.);
	float sky_ice=smoothstep(.167,.871,height+.27*wind+.097*summit_ice-.217*forest-.196*copper);
	float accumulation=.457*max(.0,rough.y)+.183*wind+.279*sky_ice+.159*fall-.112*seam;
	accumulation+=.031*rough.x+.264*glaze-.083*copper+.087*summit_ice+.142*fault;
	float ice=smoothstep(.476,.663,accumulation)*smoothstep(.0,.336,height+.448*glaze);
	float quartz=smoothstep(.137,.719,fall+.187*fold+.117*rough.y);
	vec3 slate=mix(vec3(.086,.107,.156),vec3(.357,.366,.413),quartz);
	vec3 cliff=mix(slate,vec3(.417,.371,.286),smoothstep(.383,.697,wind)*.367);
	cliff=mix(cliff,vec3(.232,.173,.138)+vec3(.391,.309,.214)*quartz,copper);
	cliff=mix(cliff,vec3(.128,.217,.168),forest*(1.-sky_ice)*.517);
	cliff*=.867+.254*fall-.349*seam;
	vec3 snow=mix(vec3(.452,.624,.758),vec3(.967,.988,1.),.23+.649*wind);
	snow+=vec3(.132,.092,.018)*copper;
	snow=mix(snow,vec3(.292,.683,.786),glaze*.537);
	vec3 albedo=mix(cliff,snow,ice)*visibility;
	vec3 sun=normalize(vec3(-.843,.286+.429*dawn,.187));
	float warmth=smoothstep(-.107,.873,dot(rough,sun));
	vec3 blue=mix(vec3(.374,.458,.719),vec3(.439,.573,.823),dawn);
	vec3 gold=mix(vec3(1.197,.976,.831),vec3(1.271,1.126,.94),dawn);
	vec3 lit=albedo*mix(blue,gold,warmth);
	float flash=pow(max(.0,dot(rough,normalize(v+sun))),13.);
	lit+=vec3(1.,.891,.72)*(.141*ice+.123*copper)*flash;
	float rim=pow(1.-clamp(dot(v,n),.0,1.),3.);
	lit+=vec3(.237,.364,.646)*rim*(.071+.418*ice);
	float sink=1.-smoothstep(-5.,9.,stone.y+2.871*shear.x);
	float cold=smoothstep(8.,76.,range);
	float haze=.039+.449*cold+.147*far_ridge+.269*cold*sink;
	if(gorge) haze+=.064+.123*sink+.087*cold;
	if(summit==5) haze+=.116+.137*(1.-glaze);
	vec3 mist=mix(vec3(.304,.303,.498),vec3(.477,.623,.798),dawn);
	mist+=vec3(.301,.164,.091)*pow(max(.0,dot(-v,sun)),4.);
	mist+=vec3(.091,.121,.113)*sink;
	ALBEDO=mix(lit,mist,min(.914,haze));
}
