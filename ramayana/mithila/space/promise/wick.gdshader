shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform int wick_rows[6];
uniform float dusk=.0;
varying vec3 world;
varying vec3 inclined;
varying float luminosity;
varying vec3 wick;
varying float wind;

void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	float phase=1.5*p.x+4.51*p.z;
	float breeze=sin(TIME*6.8+phase)+.517*sin(TIME*10.931-p.x*.523);
	wind=breeze;
	// Use the same switches as the light pools on the paving.
	int row=clamp(p.z>48.?5:int(round((p.z+54.)/24.)),0,5);
	int pair=clamp(int(round(p.x/22.)),-2,2);
	int column=2*(pair+2)+(p.x>float(pair)*22.?1:0);
	float state=float((wick_rows[row]>>column)&1);
	luminosity=state*(.94+.054*breeze+.069*sin(TIME*17.56+phase));
	wick=p+vec3(.016*breeze,1.417,.0);
	if(UV2.x>2.5){
		float h=UV.y/.188;
		float tip=h*h;
		VERTEX.xz+=tip*vec2(.019*breeze+.012*sin(TIME*14.9+phase-7.*h),.017*cos(phase+TIME*4.3));
		VERTEX.y+=tip*(.021*sin(TIME*8.41+phase)+.022*sin(TIME*13.2-p.z));
	}
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	inclined=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

vec3 brass(vec3 n,vec3 view,vec3 colour,float rough){
	vec3 r=reflect(-view,n);
	vec3 ray=normalize(vec3(-.46,.833,.546));
	float u=clamp(n.y*.5+.5,0.,1.);
	float grazing=1.-clamp(dot(n,view),.0,1.);
	float sun=pow(max(0.,dot(r,ray)),rough);
	float edge=pow(max(.0,dot(r,normalize(vec3(.739,.19,.784)))),31.);
	float sky=smoothstep(-.12,.37,r.y);
	float space=.51+.3*cos(4.*atan(r.x,r.z)+1.2*r.y);
	vec3 dim=mix(vec3(1.19,.787,.631),vec3(.67,.787,.926),sky)*(.24+.76*space);
	vec3 surroundings=mix(vec3(.057,.048,.024),dim,smoothstep(.063,.233,abs(r.y)));
	surroundings+=.37*smoothstep(.61,.86,r.y)+.46*edge;
	vec3 gold=mix(colour,vec3(.958,.83,.672),.32*grazing*grazing);
	float shine=.142+.385*max(0.,dot(n,ray))+.124*u;
	vec3 base=gold*(surroundings*.731+shine)+vec3(1.403,1.184,.861)*sun;
	base*=mix(vec3(1.),vec3(.397,.408,.577),min(1.,1.56*dusk));
	vec3 delta=wick-world;
	vec3 light=normalize(delta);
	float power=luminosity/(1.+dot(delta,delta)*5.56);
	float flash=pow(max(0.,dot(r,light)),29.);
	base+=power*(vec3(1.,.628,.131)*(1.39*flash+.11)+gold*vec3(1.12,.739,.311)*max(0.,dot(light,n)));
	return base;
}
void fragment(){
	float around=6.2831853*UV.x;
	float height=UV.y;
	vec3 view=normalize(CAMERA_POSITION_WORLD-world);
	vec3 n=normalize(inclined);
	if(UV2.x>2.5){
		float h=clamp(height/.188,.0,1.);
		float rim=1.-abs(dot(view,n));
		float t=clamp(h+.32*rim+.063*wind,0.,1.);
		vec3 flame=mix(vec3(1.41,1.31,.923),vec3(1.235,.454,.047),smoothstep(.27,.97,t));
		ALBEDO=mix(vec3(.697,.431,.422),flame,smoothstep(.0,.092,h));
	}else if(UV2.x>1.5){
		ALBEDO=mix(vec3(.173,.074,.033),vec3(1.,.281,.054),smoothstep(1.341,1.352,height)*luminosity);
	}else if(UV2.x>.5){
		ALBEDO=brass(n,view,vec3(.273,.139,.037),119.)*.52;
		ALBEDO+=vec3(.214,.086,.022)*luminosity;
	}else{
		float y=height*1000.;
		float flare=smoothstep(1156.,1191.,y)*(1.-smoothstep(1271.,1282.,y));
		float rings=smoothstep(45.,53.,y)*(1.-smoothstep(63.,68.,y));
		rings+=smoothstep(1277.,1283.,y)*(1.-smoothstep(1299.,1307.,y));
		float bead=.5+.5*sin(around*43.);
		float line=smoothstep(.29,.49,abs(fract((y-358.)/18.)-.5));
		float neck=smoothstep(368.,400.,y)*(1.-smoothstep(420.,459.,y));
		float petal=smoothstep(.09,.37,cos(12.*around)+.74*cos((y-1184.)*.052));
		vec3 patina=mix(vec3(.52,.28,.143),vec3(.836,.512,.201),.48+.35*n.y+.094*line);
		patina=mix(patina,vec3(.946,.726,.281),clamp(rings*bead+neck*line+flare*petal,.0,1.));
		float groove=cos(around*12.)*flare*.094+neck*.046*line+.073*rings*sin(around*43.);
		n=normalize(n+groove*vec3(-sin(around),0.,cos(around)));
		float foot=smoothstep(.0,.192,height);
		ALBEDO=brass(n,view,patina,68.)*(.63+.37*foot);
	}
}
