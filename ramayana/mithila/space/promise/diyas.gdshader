shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
varying vec3 light;
void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	float seed=p.x*2.39+p.z*7.16;
	float flicker=.96+sin(seed+TIME*9.18)*.079+sin(seed*.93+TIME*7.34)*.086;
	float t=UV.x;
	if(UV.y<-.5){
		if(VERTEX.y>.97)VERTEX.y=INSTANCE_CUSTOM.x;
		t=.85;
	}
	if(UV.y>.5){
		t=clamp(t,0.,1.);
		VERTEX.x+=t*t*(.010*sin(TIME*4.7+seed)+.006*sin(TIME*7.8+1.6*seed));
		VERTEX.z+=t*t*.009*cos(TIME*6.17+seed);
		VERTEX.y+=t*.081*(flicker-1.);
		light=mix(vec3(1.144,1.097,.771),vec3(1.07,.427,.033),pow(t,1.46));
		light=mix(vec3(.596,.461,.596),light,smoothstep(0.,.17,t));
        float lens=smoothstep(2.15,3.1,abs(PROJECTION_MATRIX[1].y));
        float haze=lens*smoothstep(3.45,5.3,length(p-CAMERA_POSITION_WORLD));
        light=mix(light,vec3(.92,.581,.186)*(.91+.09*flicker),haze*.849);
        // Far wicks scatter across the surrounding glow. Collapse
        // the solid cone into the oil as it leaves the focal plane.
        VERTEX*=1.-smoothstep(.18,.96,haze);
	}else{
		vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
		vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		vec3 v=normalize(CAMERA_POSITION_WORLD-world);
		vec3 to_fire=vec3(0.,.73,-1.25)-world;
		vec3 ray=normalize(to_fire);
		vec3 wick=normalize(p+vec3(.0,.087,.0)-world);
		float rim=pow(max(0.,dot(n,normalize(v+ray))),19.);
		float brass=pow(max(0.,dot(n,normalize(v+wick))),13.);
		float cast=(.7*max(.0,dot(n,ray))+1.45*rim)/(1.+dot(to_fire,to_fire)*.36);
		float soot=1.-smoothstep(.03,.21,t);
		float side=smoothstep(.23,.76,t)*(1.-smoothstep(.77,.92,t));
		float ribs=.76+.24*cos(9.*atan(VERTEX.z,VERTEX.x));
		vec3 clay=vec3(.414,.147,.056)*(.64+.24*n.x+.31*n.y)*(1.-.67*soot);
		vec3 bronze=vec3(.539,.268,.089)*(.67+.34*n.y+side*ribs*.66);
		light=mix(clay,bronze,smoothstep(.67,.88,t));
		light+=vec3(.93,.528,.132)*(cast*.85+flicker*(brass*.75+.72*max(0.,dot(n,wick))));
		if(UV.y<-.5) {
			float copper=smoothstep(-.058,.017,VERTEX.y);
			light=mix(light*vec3(.851,.89,.982),vec3(.961,.55,.153),.39*copper);
			light*=1.-.71*smoothstep(.0,.45,VERTEX.y);
		}
		if(n.y>.99&&t<.85)light=vec3(.316,.107,.011)+brass*vec3(1.1,.863,.43);
	}
}
void fragment(){ALBEDO=light;}
