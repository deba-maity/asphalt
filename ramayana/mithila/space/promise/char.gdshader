shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D bark: filter_linear, repeat_enable;
uniform vec3 fire_pit=vec3(.0,.0,-1.25);
uniform float pit_scale=1.;
varying vec3 billet;
varying vec3 p;
varying vec3 n;
varying float heat;
varying float seed;
varying float kind;
float hash(vec2 a){
	vec3 p3=fract(vec3(a.xyx)*vec3(.1031,.11369,.13787));
	p3+=dot(p3,p3.yzx+19.19);
	return fract((p3.x+p3.y)*p3.z);
}
float rough(vec2 a){
	vec2 i=floor(a);
	vec2 f=fract(a);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
void vertex(){
	seed=INSTANCE_CUSTOM.x;
	kind=INSTANCE_CUSTOM.a;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	if(kind>.4&&kind<.7)VERTEX*=.85+hash(VERTEX.xz+seed)*.31;
	if(kind>.75) {
		VERTEX.y*=.87+.23*seed;
		VERTEX.xz*=.915+.09*seed+.075*sin(VERTEX.z*163.+seed*6.+VERTEX.y*3.1);
		VERTEX.x+=.005*sin(13.*VERTEX.y+seed*12.);
	}
	billet=VERTEX;
	p=((MODEL_MATRIX*vec4(VERTEX,1.)).xyz-fire_pit)/pit_scale;
	float flicker=1.+.12*sin(TIME*7.38+seed)+.08*cos(TIME*11.586+seed*8.);
	heat=(1.-smoothstep(.016,.39,length(p.xz)))*flicker;
}
void fragment(){
	vec3 c;
	if(kind<.39){
		float bright=pow(max(.0,dot(n,normalize(vec3(-p.x,.16,-p.z)))),4.);
		float line=.58*texture(bark,vec2(p.x+p.z,p.y)*3.).x+.14*step(.71,fract(18.*(p.x+p.z)));
		float band=.33+.18*line+.49*step(.19,kind);
		c=vec3(.43,.18,.074)*band+vec3(.61,.48,.31)*(bright*.83+.16*n.y);
	}else{
		vec2 q=kind>.75?vec2((billet.x+billet.z)*182.+.4*sin(billet.y*33.),billet.y*11.):p.xz*72.;
		float grain=texture(bark,q*vec2(.127,.08)+seed).x;
		float knots=rough(q+11.*seed);
		float crack=rough(q*2.87+knots+seed*7.);
		float soot=rough(q*6.13+knots);
		float pulse=mix(.79,1.15,seed)*heat;
		float ember=.21+heat*.69+.086*soot;
		if(kind>.75){
			float cut=abs(billet.y)-(.2175+.0575*seed);
			float rings=.5+.5*cos(length(billet.xz)*670.+grain*3.4);
			if(cut>-.001){soot=rings*.57;grain=.39+.085*rings;}
			ember=heat*.385+.073+.76*smoothstep(.56,.76,grain*.82+crack*.18)+.19*n.y*heat;
		}
		float ash=.051+(.085*knots+.108*grain+.136*soot)*(.63+.31*n.y);
		c=vec3(1.,.82,.77)*ash;
		c+=vec3(.82,.177,.024)*smoothstep(.19,.76,ember);
		c+=vec3(.58,.46,.041)*smoothstep(.57,.98,ember)*pulse;
	}
	ALBEDO=c;
}
