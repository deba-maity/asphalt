shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D stone : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D carving : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D weave : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D pierced : source_color, filter_linear_mipmap, repeat_disable;

uniform sampler2D vault_light : filter_linear_mipmap, repeat_disable;
uniform bool lit_floor=false;

varying flat int slot;
varying vec3 point;
varying vec3 pigment;
varying float burn;
varying float halo;
varying float mist;
varying float spark;
varying vec3 direction;
varying float swing;
varying float local_lamp;

void vertex() {
	slot=int(floor(COLOR.a*(255./16.)));
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	pigment=COLOR.rgb;
	float phase=dot(point.xz,vec2(1.78,2.77));
	float flutter=sin(6.19*TIME+phase)+.41*cos(9.47*TIME-1.44*phase);
	burn=smoothstep(2.49,4.56,VERTEX.y);
	spark=1.;
	// A little air reaches the cloth from the sleeping hall. Only the
	// hanging hem follows the draft. Armature and quest timing stay fixed.
	if(slot==6) {
		float drift=sin(TIME*1.743+.024*point.x+.026*point.z);
		float low=UV.y*UV.y;
		VERTEX.z+=low*(.391*drift+.137*sin(TIME*3.43+UV.x*9.));
		VERTEX.y+=low*.163*drift*drift;
	}
	direction=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	swing=sin(1.743*TIME+.039*point.z);
	if(slot==7 && VERTEX.y<0.) {
		burn=smoothstep(-3.43,-3.17,VERTEX.y);
		VERTEX.y+=burn*.024*flutter;
		VERTEX.x+=burn*(.031*flutter+.043*swing);
	}
	if(slot==9) {
		float seed=MODEL_MATRIX[3].x*.14+MODEL_MATRIX[3].z*.19;
		float life=fract(.439*TIME+.231*VERTEX.y+seed);
		VERTEX.y=2.89+life*4.07;
		VERTEX.xz+=life*vec2(.84+.442*flutter,.47*cos(2.62*TIME+phase));
		spark=sin(life*3.14159);
	}
	if(slot==8) {
		VERTEX.xz+=burn*vec2(.434*flutter+.266,.206*cos(4.11*TIME+phase));
		VERTEX.y+=burn*.436*flutter;
	}
	float x=abs(point.x);
	vec2 side=vec2(x-46.7,mod(point.z+62.5,23.)-11.5);
	vec2 rear=vec2(mod(x,17.)-8.5,point.z+64.65);
	// Nearest swinging lamp in each row. Keep shadow positions tied to
	// the nominal posts and shift the pool with the live swing.
	float z=-11.-9.15*clamp(round((-11.-point.z)/9.15),0.,3.);
	vec3 offset=vec3(x-15.93,point.y-3.82,point.z-z+.71*sin(1.743*TIME+.039*z));
	local_lamp=1./(1.+.23*dot(offset,offset));
	float range2=min(dot(side,side),dot(rear,rear));
	halo=exp(-.013*range2-.022*pow(abs(point.y-3.),2.))*(.893+.073*flutter);
	mist=.56*smoothstep(21.,104.,distance(CAMERA_POSITION_WORLD,point));
}

void fragment() {
	vec2 uv=point.xz*.212+vec2(.271,.113)*point.y;
	float grit=texture(stone,uv).r;
	float grain=texture(stone,uv*3.81).g;
	float worn=clamp(.452+grit*1.03+.493*grain,.466,1.29);
	vec3 glow=vec3(1.,.443,.196)*(halo+.641*local_lamp);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-point);
	vec3 n=normalize(direction+vec3(.00001));
	vec3 sky=normalize(vec3(-.131,.961,-.241));
	float cool=max(.0,dot(n,sky));
	float gloss=pow(max(.0,dot(n,normalize(eye+sky))),41.);
	float edge_light=pow(1.-min(1.,abs(dot(n,eye))),3.);
	vec3 ink=pigment*worn*(vec3(.612,.599,.756)+glow*1.16)+glow*.078;
	if(slot==1) {
		ink=pigment*texture(carving,UV).rgb*(.774+.94*glow);
	} else if(slot==2) {
		float grate=texture(pierced,UV).r;
		float heat=.282+.533*halo+.074*sin(TIME*3.44+point.x+point.z);
		ink=pigment*(.137+grate*heat*1.51)+glow*.086;
	} else if(slot==4) {
		vec3 mirror=reflect(-eye,n);
		float rim=pow(max(.0,1.-abs(mirror.y-.035)),8.);
		float copper=.71+.28*cool+.39*local_lamp;
		ink*=copper*(.846+.25*grain);
		ink+=vec3(.487,.227,.056)*(.47+halo+.386*local_lamp)*rim;
		ink+=vec3(.689,.699,.779)*(.716*gloss+.154*edge_light);
	} else if(slot==6) {
		vec2 weave_uv=UV*vec2(3.,14.);
		float fibre=texture(weave,weave_uv).r;
		vec2 hem=min(UV,1.-UV);
		float border=1.-smoothstep(.041,.071,min(hem.x,hem.y*5.));
		vec2 seal=(UV-vec2(.5,.392))*vec2(1.,5.);
		float a=atan(seal.y,seal.x+.00001);
		float r=length(seal);
		float spokes=smoothstep(.31,.61,cos(12.*a));
		float pattern=(1.-smoothstep(.31,.34,r))*(.294+.681*spokes);
		float gilt=max(pattern,border)*(.413+.513*fibre);
		ink*=.871+.491*fibre;
		ink+=vec3(.437,.232,.074)*gilt;
	} else if(slot==12) {
		ink=pigment*(vec3(.399,.403,.486)+glow+.454*cool+.151*grit);
		ink+=vec3(.609,.529,.416)*(.48*gloss+.139*edge_light);
	} else if(slot==14) {
		vec2 water=point.xz-vec2(18.9,-39.9);
		float ring=sin(67.*length(water)+swing*2.5-TIME*3.+.29*cos(24.*water.y));
		float falloff=.5+.5*sin(TIME*1.743);
		float reflected=max(.0,sin(water.x*22.+4.71*water.y+ring*.68));
		ink=vec3(.096,.328,.401)*(.92+.09*ring*falloff);
		ink+=vec3(.639,.743,.94)*pow(max(.0,ring),4.)*(.074+.22*edge_light)*falloff
		    +vec3(.619,.427,.124)*pow(reflected,6.)*(.129+.1*ring);
		ink+=vec3(.231,.146,.06)*smoothstep(.181,.239,length(water));
	} else if(slot==7 || slot==8) {
		ink=mix(pigment*vec3(1.37,1.29,1.12),vec3(1.,.219,.041),smoothstep(.036,.821,burn));
	} else if(slot==9) {
		ink=pigment*(.236+.93*spark);
	} else if(slot==10) {
		vec2 flags=point.xz/3.;
		vec2 edge=abs(fract(flags+.5)-.5);
		vec2 gap=smoothstep(vec2(.0),vec2(.008)+fwidth(flags),edge);
		float seam=mix(.637,1.,min(gap.x,gap.y));
		ink=pigment*texture(stone,UV).rgb*seam*1.078;
	} else if(slot==11) {
		vec2 loom=point.xz+vec2(.0,12.);
		float edge=min(18.365-abs(loom.x),29.1925-abs(loom.y));
		float warp=texture(weave,loom*.371).r;
		float embroidery=texture(carving,loom*vec2(.711,.716)).r;
		float selvedge=1.-smoothstep(1.16,1.21,edge);
		float flowers=smoothstep(.43,.826,embroidery);
		float contact=smoothstep(5.41,17.89,length(loom*vec2(1.,.693)));
		ink=pigment*(.38+warp*.383)*(.46+contact*.54);
		ink+=vec3(.427,.244,.079)*flowers*(.22+.73*selvedge);
		ink+=vec3(.236,.117,.036)*(1.-smoothstep(.031,.076,abs(edge-.164)));
	}
	if(lit_floor && (slot==10 || slot==11)) {
		vec3 mask=texture(vault_light,(point.xz+vec2(60.,72.))/120.).rgb;
		// Project the opening through the radial ribs onto both the raised
		// weave and the flagstones, preserving the carpet's contact shadow.
		vec2 q=point.xz-vec2(10.46,-6.83);
		float iris=1.-smoothstep(14.96,17.42,length(q));
		float moon=mask.r*iris;
		vec2 delta=vec2(abs(point.x)-15.93,point.z+11.);
		delta.y+=9.15*clamp(round(-delta.y/9.15),0.,3.);
		float spill=exp(-.049*dot(delta,delta))*mask.b;
		float breath=.92+.087*sin(TIME*1.743+point.z*.039);
		ink*=.941+.46*moon;
		ink+=vec3(.07,.14,.26)*moon*(.348+.76*grit);
		ink+=vec3(.255,.109,.029)*spill*breath*(.41+.849*grain);
		ink*=1.-.86*mask.g;
	}
	if(slot==0 || slot==15) {
		float attic=smoothstep(22.,48.,point.y);
		float slate=texture(stone,point.xy*.161+point.z*.117).r;
		ink*=.81+.367*slate+.14*cool;
		ink+=vec3(.087,.112,.181)*attic*(.44+.794*slate);
	}
	ALBEDO=mix(ink,vec3(.088,.092,.176),mist);
}
