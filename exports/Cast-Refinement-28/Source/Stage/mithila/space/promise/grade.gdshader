shader_type canvas_item;
uniform int sita_portrait=0;
uniform vec3 hue5=vec3(.0);
uniform float dusk=0.;
uniform float cut=0.;
uniform float dread=0.;
uniform float watch=0.;
uniform float gold=0.;
uniform float storm=0.;
uniform float lightning=0.;
uniform int quality=0;
const vec3 LUMA=vec3(.243,.678,.079);

// Light passing through the lens spreads onto darker pixels. Work with the
// highlights only. Several radii keep tiny gems local and open up the flame.
vec3 flare(vec3 value){
	float l=dot(value,LUMA);
	float hot=max(l,.79*value.r);
	return value*value*smoothstep(.663,.965,hot);
}

vec3 negative(vec3 x){
	// Soft shoulder, slightly raised black floor and more separation
	// in the midtones. This input has already been display encoded.
	x=max(vec3(.0),x);
	vec3 toe=x*x*(3.-2.*min(vec3(1.),x));
	vec3 c=mix(x,toe,.26);
	vec3 t=max(vec3(.0),c-.814);
	return .011+c-t+t/(1.+t*1.87);
}

void fragment(){
	vec4 original=texture(TEXTURE,UV);
	vec3 c=original.rgb;
	vec2 d=UV-.5;
	float night=clamp(dusk,0.,1.);
	vec3 halation=vec3(0.);
	if(quality>0){
		// Use the internal 3D resolution, independent of UI scaling.
		vec2 u=TEXTURE_PIXEL_SIZE;
		vec3 b=texture(TEXTURE,UV+vec2(u.x,0.)).rgb;
		vec3 a=texture(TEXTURE,UV-vec2(u.x,0.)).rgb;
		vec3 l=texture(TEXTURE,UV+vec2(0.,u.y)).rgb;
		vec3 r=texture(TEXTURE,UV-vec2(0.,u.y)).rgb;
		vec3 lo=min(min(a,b),min(l,r));
		vec3 hi=max(max(a,b),max(l,r));
		vec3 mean=(a+b+l+r)*.25;
		float span=dot(hi-lo,LUMA);
		// Recover fabric and face detail after adaptive resolution. Avoid
		// sharpening glint edges and very fine strands against the sky.
		float strength=.29-.48*smoothstep(.15,.48,span);
		if(sita_portrait>0)strength=.179-.373*smoothstep(.087,.39,span);
		c=clamp(c+(c-mean)*strength,min(c,lo),max(c,hi));
		halation=.29*flare(mean);
		vec2 arm=vec2(1.,0.);
		mat2 turn=mat2(vec2(-.737369,.67549),vec2(-.67549,-.737369));
		int count=quality==2?12:6;
		for(int i=0;i<12;i++){
			if(i>=count)break;
			float t=(float(i)+.54)/float(count);
			vec2 px=arm*(.0022+.020*t*t)*vec2(u.x/u.y,1.);
			vec3 near=texture(TEXTURE,clamp(UV+px,vec2(.0),vec2(1.))).rgb;
			halation+=flare(near)*(.71/float(count));
			arm=turn*arm;
		}
	}
	float y=dot(c,LUMA);
	float warmth=smoothstep(.25,.86,y);
	float open=1.-smoothstep(.04,.46,y);
	vec3 grey=mix(vec3(y),c,.923+night*.063-.085*open);
	vec3 key=mix(vec3(-.004,.006,.018),vec3(.052,.023,-.013),warmth);
	vec3 base=grey+key;
	vec3 twilight=base*mix(vec3(.586,.697,.868),vec3(1.028,.823,.659),smoothstep(.15,.88,y));
	twilight+=vec3(.087,.025,-.019)*smoothstep(.28,.87,c.r-c.b*.31);
	base=mix(base,twilight,night);
	base+=vec3(.062,.019,-.029)*gold*smoothstep(.2,.8,y);
	if(watch>.0){
		vec2 delta=(UV-vec2(.49,.752))*vec2(1.45,1.);
		float pool=exp(-dot(delta,delta)*5.25)*(.916+.059*sin(TIME*5.3)+.024*cos(TIME*13.72));
		vec3 dark=base*vec3(.411,.529,.681)+vec3(.008,.012,.023);
		vec3 fire=base*vec3(1.173,.62,.242)+vec3(.042,.006,.0);
		base=mix(base,dark+fire*pool,watch);
	}
	if(storm>.0){
		vec3 haze=mix(c,vec3(y),.237)*vec3(.754,.899,1.11)+vec3(.003,.014,.026);
		base=mix(base,haze+lightning*vec3(.271,.337,.381)*(.42+.74*y),storm);
	}
	vec3 film=negative(base*(1.053+.026*night)+vec3(.012));
	film+=vec3(.018,.029,.043)*open;
	film+=halation*mix(vec3(.177,.152,.122),vec3(.368,.215,.119),night)*(1.-film*.816);
	if(sita_portrait>0) {
        // Preserve luminance on the ivory while giving the deeper
        // shadows a little of the blue hour or open garden.
        float day=sita_portrait==3?1.:.0;
        vec3 warmth_bias=mix(vec3(1.014,.991,.964),vec3(1.032,1.004,.942),day);
        vec3 blue=mix(vec3(.010,.023,.039),vec3(.004,.022,.025),day);
        float value=dot(film,LUMA);
        float lit=smoothstep(.262,.83,value);
        float shade=1.-smoothstep(.027,.366,value);
        // Filmic compression on bright skin and metal, with fine,
        // high-frequency grain confined to the moving 3D picture.
        vec3 skin=mix(vec3(value),film,mix(.945,.988,day));
        skin*=mix(vec3(.987,1.003,1.022),warmth_bias,lit);
        skin+=mix(vec3(-.021,-.014,-.012),blue,shade)*shade;
        vec3 e=max(skin-vec3(.763,.764,.717),vec3(0.));
        skin-=.79*e*e/(.62+e);
        vec3 veil=halation*mix(vec3(.27,.126,.096),vec3(.126,.109,.071),day);
        skin+=veil*(1.-.63*skin);
        vec3 hashp=fract(vec3(FRAGCOORD.xyx)*vec3(.1031,.11369,.13787));
        hashp+=dot(hashp,hashp.yzx+19.19);
        float fine=fract((hashp.x+hashp.y)*hashp.z);
        skin+=vec3((fine-.5)*.011)*(.665+.335*lit);
        vec3 midtone=skin*(1.-skin);
        skin+=midtone*(skin-.398)*mix(.13,.106,day);

        float depth25=dot(skin,LUMA);
        vec3 cool=vec3(-.017,.004,.017)*(1.-smoothstep(.0,.525,depth25));
        vec3 amber=vec3(.009,.004,-.006)*smoothstep(.31,.876,depth25);
        film=skin+cool+amber+halation*vec3(.109,.081,.046);
        film*=vec3(.938,.897,.92)+vec3(.089,.124,.1)*smoothstep(.031,.539,depth25);
        film=mix(film,vec3(dot(LUMA,film)),.061);
        film=mix(film,film*film*(vec3(3.)-film*2.),.081*day);
        film+=day*vec3(.007,.009,.014);
        film+=hue5.x*(vec3(.074,.022,-.043)*value+vec3(.01,-.002,.006)*(1.-value));
        film+=hue5.y*vec3(-.034,.009,.035)*(1.-lit);
        film*=1.+hue5.z;
        film+=.039*(film-vec3(dot(film,LUMA)));

    }
	if(dread>0.){
		// Blue shadow at the edges, with a narrow amber range for brass
		// and fire. The passage subtitles are above this picture layer.
		float rim=smoothstep(.018,.37,dot(d,d));
		float metal=smoothstep(.27,.76,film.r)*smoothstep(.02,.36,film.r-film.b);
		vec3 shade=film*vec3(.61,.72,.89)+vec3(.003,.006,.018);
		vec3 ember=film*vec3(1.13,.91,.68);
		film=mix(film,mix(shade,ember,metal)*(1.-.48*rim),dread);
	}
	float vignette=1.-smoothstep(.043,.57,dot(d,d))*(.27-.064*warmth);
	COLOR=vec4(film*vignette*(1.-cut),original.a);
}
