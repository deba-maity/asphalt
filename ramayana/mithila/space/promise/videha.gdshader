shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled;
varying vec3 plaster;

void vertex(){
	vec3 p=VERTEX;
	float gilded=step(.5,UV.y)*(1.-step(1.5,UV.y));
	float flag=step(1.5,UV.y);
	float u=UV.x;
	float gust=TIME*3.31+.18*p.x+1.14*sin(.17*p.z+TIME*1.77)-7.66*u;
	p.z+=u*(.265*sin(gust)+.116*sin(1.99*gust-.38));
	p.y+=u*(.14*sin(gust+.97)+.066*sin(gust*1.787));
	VERTEX=p;
	vec3 n=normalize(NORMAL);
	vec3 light=normalize(vec3(-.371,.749,.537));
	float sky=.5+.5*n.y;
	float warm=clamp(dot(n,light)+.12,.0,1.);
	vec3 sun=vec3(.771,.631,.413)*warm;
	vec3 ambient=vec3(.456,.496,.636)*(.76+.49*sky);
	vec3 surface=COLOR.rgb*(ambient+sun);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-p);
	float shine=pow(max(.0,dot(n,normalize(light+eye))),6.);
	surface+=vec3(1.,.849,.52)*gilded*(.253+1.43*shine);
	surface+=vec3(.327,.15,.031)*step(.78,COLOR.r)*warm*sky;
	surface=mix(surface,vec3(.832,.175,.043)*(.87+.196*sin(gust)),flag);
	float reach=distance(p,CAMERA_POSITION_WORLD);
	vec3 veil=mix(vec3(.572,.69,.729),vec3(.971,.805,.642),.32+.173*sky);
	float haze=.136+.289*smoothstep(24.,77.,reach)+.227*(1.-smoothstep(.0,8.6,p.y));
	plaster=mix(surface,veil,haze);
}
void fragment(){
	ALBEDO=plaster;
}
