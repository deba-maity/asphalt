shader_type spatial;
render_mode cull_back, unshaded, shadows_disabled;

uniform sampler2D mineral : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D clay : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D detail : source_color, filter_linear_mipmap, repeat_enable;
uniform float evening = 0.;
varying vec3 loc;
varying vec3 gaze;
varying vec3 slope;
varying flat int paint;

void vertex(){
	paint=int(floor(COLOR.a*(255./16.)));
	if(paint==8){
		float reach=smoothstep(.0,5.92,VERTEX.y);
		float wind=TIME*1.751+MODEL_MATRIX[3].x*.831+VERTEX.z*.511;
		VERTEX.x+=sin(wind)*(.041+reach*.123);
		VERTEX.y+=.058*reach*sin(wind*1.489);
	}
	vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	loc=world-vec3(.0,184.,.0);
	gaze=CAMERA_POSITION_WORLD-world;
	slope=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

void fragment(){
	vec3 n=normalize(slope);
	vec3 key=normalize(vec3(-.416,.54-.319*evening,.583));
	float facing=dot(key,n);
	float bright=smoothstep(-.417,.883,facing);
	vec3 sky=mix(vec3(.443,.531,.614),vec3(.32,.346,.511),evening);
	vec3 sun=mix(vec3(1.248,1.161,.972),vec3(1.318,.871,.631),evening);
	vec3 light=mix(sky,sun,bright);
	vec3 base=COLOR.rgb;
	vec3 eye=normalize(gaze);
	vec3 half_vector=normalize(eye+key);
	float spec=pow(clamp(dot(half_vector,n),.0,1.),23.);
	float fresnel=pow(1.-abs(clamp(dot(eye,n),-1.,1.)),3.);
	float wet=1.-smoothstep(.106,.681,loc.y);
	float gloss=.0;
	if(paint==0){
		vec2 q=loc.xz;
		vec3 grain=texture(clay,q*.47).rgb;
		float silt=texture(clay,q*.193+.429).r;
		float ground=texture(mineral,q*.721+grain.gr*.013).g;
		float marbling=texture(detail,q*mat2(vec2(.047,.113),vec2(.169,-.057))+.084*grain.rg).g;
		float warp=sin(q.x*1.117+q.y*.48)+.371*sin(q.y*1.673-q.x*1.669);
		float ripple=cos(q.y*24.331+2.571*warp+silt*13.151+1.983*marbling);
		base*=.112+1.341*grain.g+.324*ground+.451*marbling+.414*(silt-.531);
		base*=1.+.038*ripple*smoothstep(.044,.488,marbling);
		wet=1.-smoothstep(.069,.411,loc.y+.111*(marbling-.316)+.036*ripple);
		base=mix(base,base*vec3(.673,.773,.834),wet);
		float front=1.171+.261*sin(1.91*TIME+q.x*.941)+.164*cos(2.117*q.x-1.311*TIME);
		front-=smoothstep(1.331,3.484,abs(q.x))*(.347+.231*sin(q.x*1.279)+.133*cos(q.x*2.119));
		float foam=1.-smoothstep(-.141,.216,q.y-front+.579*(grain.g-.422));
		float pool=smoothstep(.19,.61,grain.g+.571*(silt-.481));
		base=mix(base,vec3(.611,.771,.756),foam*(.176+.586*pool));
		gloss=wet*(.137*spec+.272*fresnel)*(.531+.622*grain.r);
		float rest=length((q-vec2(13.368,2.12))*vec2(.569,.983));
		base*=.541+.459*smoothstep(2.131,4.146,rest);
	} else if(paint==1){
		base*=.831+.256*bright;
		gloss=spec*.711;
	} else if(paint==3){
		base*=.43+1.111*texture(detail,UV*vec2(.441,.239)).rgb;
	} else if(paint==8){
		light=mix(sky,sun,.273+.451*abs(facing))*vec3(.877,.947,1.03);
		base*=.698+.311*smoothstep(.0,2.11,loc.y);
	} else {
		vec3 axes=n*n;
		vec3 q=loc*.388;
		float grain=texture(mineral,q.xy).r*axes.z+texture(mineral,q.xz).r*axes.y+texture(mineral,q.zy).r*axes.x;
		vec2 fault=vec2(q.z+.473*q.x,q.y-.621*q.x);
		float veins=texture(detail,fault+.037*grain).g;
		float lining=smoothstep(.136,.511,veins+.174*(grain-.37));
		base*=.391+.531*grain+.612*lining;
		base*=1.-.491*wet;
		float moss=smoothstep(.46,1.17,.83*n.y+.561*veins);
		base*=mix(vec3(1.),vec3(.727,.893,.614),moss*(1.-wet));
		gloss=wet*(.311*spec+.187*fresnel)*lining;
	}
	vec3 colour=base*light+vec3(.892,.919,.981)*gloss;
	vec3 air=mix(vec3(.74,.834,.916),vec3(.59,.473,.517),evening);
	ALBEDO=mix(colour,air,.706*smoothstep(11.,62.,length(gaze)));
}
