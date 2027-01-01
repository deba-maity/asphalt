shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://mithila/space/skylight.gdshaderinc"
#include "res://mithila/space/weather.gdshaderinc"
uniform float ember = 0.;
varying vec3 ray;

void vertex() {
	ray=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-CAMERA_POSITION_WORLD;
}

// A continuous stereographic chart keeps stars fixed while the player
// turns. Filter the smallest ones before they become subpixel highlights.
float stars(vec3 d){
	vec2 p=241.*d.xz/max(1.+d.y,.41);
	float width=max(.069,length(fwidth(p))*.485);
	vec2 index=floor(p);
	vec3 seed=fract(index.xyx*vec3(.1731,.1272,.1471));
	seed+=dot(seed,seed.zyx+33.19);
	vec3 random=fract((seed.xxy+seed.yzz)*seed.zyx);
	vec2 delta=fract(p)-.32-.36*random.xy;
	float core=(1.-smoothstep(.011,.087+width,length(delta)))*(.072/width);
	return core*smoothstep(.942,1.,random.z)*smoothstep(.083,.57,d.y);
}

void fragment() {
	vec3 d=normalize(ray);
	float band=smoothstep(-.075,.58,d.y);
	vec3 night=mix(vec3(.254,.229,.318),vec3(.029,.042,.112),band);
	vec3 moon=normalize(vec3(-.48,.41,-.77));
	float halo=max(0.,dot(moon,d));
	vec3 right=normalize(cross(moon,vec3(.0,1.,.0)));
	vec2 disk=vec2(dot(d,right),dot(d,cross(right,moon)))*27.;
	float r=length(disk);
	float edge=max(fwidth(r),.009);
	float body=(1.-smoothstep(.983-edge,.988+edge,r))*smoothstep(.98,.999,halo);
	float basin=textureLod(heavens,vec2(.517,.196)+.063*disk,.86).r;
	vec3 silver=mix(vec3(.67,.775,.936),vec3(.996,.932,.811),basin);
	night+=vec3(.557,.689,.914)*(.269*pow(halo,47.)+.249*pow(halo,357.));
	night+=stars(d)*vec3(.854,.937,1.);
	night=mix(night,silver*(1.-.155*smoothstep(.572,1.,r)),body);
	vec3 clouds=sky_clouds(normalize(d+vec3(.0,.065,.0)),1.,.27);
	clouds=weather(clouds,d,1.,.0,CAMERA_POSITION_WORLD.xz);
	float depth=smoothstep(.219,.522,clouds.b);
	float cover=smoothstep(.027,.324,d.y)*mix(.123,.691,depth)*(1.-.861*pow(halo,392.));
	night=mix(night,clouds*vec3(.533,.617,.891),cover);
	// Reflected fire behind the city catches the underside of the banks.
	float smoke=textureLod(heavens,vec2(.5+.15915494*atan(d.x,d.z)+.019*sin(TIME*.063),.331-.101*d.y),1.73).r;
	float glow=(1.-smoothstep(-.088,.456,d.y))*(.387+.492*smoke+.249*depth);
	ALBEDO=night+vec3(.524,.129,.034)*glow*ember;
}
