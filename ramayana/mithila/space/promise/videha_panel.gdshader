shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// The two passes sample the same pinned selvage. The second projects
// a virtual image onto the actual octagonal pool under this screen.
uniform float gust=.0;
uniform float parted=.0;
uniform float secured=.0;
uniform float air=.0;
uniform bool reflection=false;
uniform sampler2D weave:source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 pool=vec3(-33.,.158,36.);
varying vec3 silk_p;
varying vec3 warp;
varying vec2 mirror_ray;

vec3 cloth(vec2 q){
	float row=q.y;
	float loose=1.-smoothstep(.71,1.,row);
	float edge=parted*(.795+.205*loose);
	float u=q.x*(1.-edge*.687);
	float ridge=q.x*32.7+.348*sin(4.*row+air*2.55)+.511*row;
	float gust_wave=sin(4.18*row-air*3.712+q.x*4.01);
	float dip=sin(q.x*3.141593);
	float curl=(.017+.036*parted)*sin(ridge)+.013*cos(ridge*1.84);
	float swing=(.013+.094*gust)*gust_wave;
	float distance=.174+loose*(curl+swing)+.045*parted;
	float height=.542+1.744*row-.115*dip*loose+.034*gust*loose*sin(q.x*5.7+air*2.87);
	height+=.142*parted*loose*q.x;
	return vec3(-1.312+1.35*u,height,distance);
}

void vertex(){
	vec3 p=cloth(UV);
	silk_p=(MODEL_MATRIX*vec4(p,1.)).xyz;
	warp=normalize(MODEL_NORMAL_MATRIX*cross(cloth(UV+vec2(.0021,.0))-p,cloth(UV+vec2(.0,.0021))-p));
	mirror_ray=vec2(0.);
	vec3 point=silk_p;
	if(reflection){
		vec3 ray=CAMERA_POSITION_WORLD-pool;
		float ratio=ray.y/max(.0001,ray.y+point.y-pool.y);
		mirror_ray=mix(ray.xz,point.xz-pool.xz,ratio);
		point=pool+vec3(mirror_ray.x,.005,mirror_ray.y);
	}
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(point,1.);
}

float border(float v){
	float line=1.-smoothstep(.0012,.0026,abs(v-.008));
	line+=1.-smoothstep(.0009,.0021,abs(v-.016));
	line+=1.-smoothstep(.002,.004,abs(v-.055));
	return clamp(line,0.,1.);
}

void fragment(){
	vec2 q=UV;
	if(reflection){
		vec2 plane=abs(mirror_ray);
		if(max(plane.x,plane.y)>6.61 || plane.x+plane.y>9.29)discard;
		q+=.0028*vec2(sin(plane.x*28.+air*2.13),sin(plane.y*31.+air*1.44));
	}
	float side=min(q.x,1.-q.x);
	float top=min(q.y,1.-q.y);
	float selvedge=min(side,top);
	float band=border(selvedge);
	vec2 coords=side<top?vec2(side,q.y):vec2(top,q.x);
	vec2 tile=fract(vec2((coords.x-.016)*25.65,coords.y*29.))-vec2(.5);
	float diamond=abs(tile.x)+abs(tile.y);
	float flower=1.-smoothstep(.215,.32,diamond);
	band+=step(.017,coords.x)*step(coords.x,.053)*(flower+.51*step(.338,diamond)*step(diamond,.453));
	vec2 yarn=vec2((q.x-.98)*183.,fract(q.y*138.+q.x*9.)-.5);
	float stitch=(1.-smoothstep(.166,.281,length(vec2(max(0.,abs(yarn.x)-.866),yarn.y))))*(1.-smoothstep(.324,.334,q.y)+secured*smoothstep(.324,.334,q.y));
	band=max(band,stitch);
	vec2 leaves=fract((q+vec2(.023*floor(q.y*13.),.0))*vec2(11.,13.))-.5;
	float bud=1.-smoothstep(.107,.17,abs(leaves.x)*1.64+abs(leaves.y));
	float gold=clamp(band+bud*.76*step(.071,selvedge),0.,1.);
	vec3 n=normalize(warp);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-silk_p);
	if(dot(n,eye)<0.)n=-n;
	vec3 sun=normalize(vec3(-.55,.67,.45));
	float bend=max(0.,dot(n,sun));
	float grain=texture(weave,q*5.11).r;
	float glint=pow(max(0.,dot(n,normalize(eye+sun))),16.);
	vec3 blue=mix(vec3(.004,.032,.156),vec3(.016,.248,.544),bend);
	blue+=vec3(.018,.061,.112)*grain;
	vec3 metal=mix(vec3(.39,.129,.026),vec3(1.,.758,.356),bend+.156*grain);
	vec3 base=mix(blue,metal,gold)+glint*vec3(.17,.176,.189)*(1.+2.46*gold);
	vec3 tint=reflection?mix(vec3(.031,.092,.087),base.bgr*vec3(.15,.51,.71)+base*.43,.76):base;
	ALBEDO=tint;
}
