shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D stone : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D carving : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D weave : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D pierced : source_color, filter_linear_mipmap, repeat_disable;

varying flat int slot;
varying vec3 point;
varying vec3 pigment;
varying float burn;
varying float halo;
varying float mist;
varying float spark;

void vertex() {
	slot=int(floor(COLOR.a*(255./16.)));
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	pigment=COLOR.rgb;
	float phase=dot(point.xz,vec2(1.78,2.77));
	float flutter=sin(6.19*TIME+phase)+.41*cos(9.47*TIME-1.44*phase);
	burn=smoothstep(2.49,4.56,VERTEX.y);
	spark=1.;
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
	float range2=min(dot(side,side),dot(rear,rear));
	halo=exp(-.013*range2-.022*pow(abs(point.y-3.),2.))*(.893+.073*flutter);
	mist=.56*smoothstep(21.,104.,distance(CAMERA_POSITION_WORLD,point));
}

void fragment() {
	vec2 uv=point.xz*.212+vec2(.271,.113)*point.y;
	float grit=texture(stone,uv).r;
	float grain=texture(stone,uv*3.81).g;
	float worn=clamp(.452+grit*1.03+.493*grain,.466,1.29);
	vec3 glow=vec3(1.,.443,.196)*halo;
	vec3 ink=pigment*worn*(vec3(.612,.599,.756)+glow*1.16)+glow*.078;
	if(slot==1) {
		ink=pigment*texture(carving,UV).rgb*(.774+.94*glow);
	} else if(slot==2) {
		float grate=texture(pierced,UV).r;
		float heat=.282+.533*halo+.074*sin(TIME*3.44+point.x+point.z);
		ink=pigment*(.137+grate*heat*1.51)+glow*.086;
	} else if(slot==4) {
		ink*=.581+.271*max(.0,NORMAL.y);
		ink+=vec3(.387,.158,.051)*(.57+halo)*pow(max(.0,1.-abs(NORMAL.z-.44)),9.);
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
	ALBEDO=mix(ink,vec3(.088,.092,.176),mist);
}
