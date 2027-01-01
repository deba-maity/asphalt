shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled;
uniform sampler2D sandstone : source_color,filter_linear_mipmap,repeat_enable;
varying vec3 plaster;
varying vec2 blocks;
varying float masonry;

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
	blocks=abs(n.y)>.781?p.xz:vec2(dot(p.xz,normalize(n.zx*vec2(1.,-1.)+vec2(.0001))),p.y);
	masonry=(1.-gilded)*(1.-flag)*(1.-smoothstep(55.,91.,distance(p,CAMERA_POSITION_WORLD)));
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
	float haze=.068+.267*smoothstep(24.,86.,reach)+.124*(1.-smoothstep(.0,8.6,p.y));
	plaster=mix(surface,veil,haze);
}
void fragment(){
	// Lime plaster over broad courses. Keep ornament and streamers clear.
	vec2 tile=blocks*vec2(.91,1.784);
	tile.x+=mod(floor(tile.y),2.)*.5;
	vec2 width=max(fwidth(blocks),vec2(.002));
	float salt=texture(sandstone,blocks*.32).g;
	float stain=fract(dot(floor(tile),vec2(.719,.438)));
	vec2 edge=abs(fract(tile+.039*salt)-.5);
	vec2 joint=smoothstep(vec2(.466)-width*.44,vec2(.509)+width*.371,edge);
	float mortar=max(joint.x,joint.y)*(1.-smoothstep(.043,.33,length(width)));
	float age=.912+.211*(salt-.238)+.079*stain-.19*mortar;
	ALBEDO=plaster*mix(1.,age,masonry);
}
