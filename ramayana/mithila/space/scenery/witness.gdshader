shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

// The four layers share the same grain as the field. Project it in
// metres so longer cart paths do not stretch footprints or catchlights.
uniform sampler2D earth : source_color, filter_linear_mipmap, repeat_enable;
uniform float dusk = 0.;
uniform int kind = 0;
varying vec3 point;
varying vec3 normal;
varying float near_field;

void vertex(){
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	near_field=1.-smoothstep(21.,36.,distance(CAMERA_POSITION_WORLD,point));
}

void fragment(){
	vec3 eye=normalize(CAMERA_POSITION_WORLD-point);
	vec3 n=normalize(normal);
	if(n.y<0.)n=-n;
	vec3 grain=texture(earth,point.xz*vec2(.917,.674)).rgb;
	float fine=texture(earth,point.xz*vec2(3.813,4.921)).g-.412;
	float dust=grain.r-.39;
	float side=dot(n,vec3(-.491,.0,.756));
	vec3 tint=mix(vec3(1.,.937,.812),vec3(.542,.507,.634),dusk);
	vec3 pigment;
	float strength;
	if(kind==3){
		// A copper edge, dark centre and moving highlight distinguish
		// the oil from the powdery, dry wheel ruts.
		float edge=abs(UV.x);
		float lip=smoothstep(.591,.891,edge+.215*fine+.073*dust);
		float gleam=pow(max(.0,dot(eye,reflect(normalize(vec3(-.47,-.783,-.608)),n))),8.);
		float rim=pow(1.-max(.0,dot(eye,n)),2.);
		pigment=mix(vec3(.126,.073,.017),vec3(.551,.311,.076),lip*.489);
		pigment*=.678+.612*grain.g+.531*fine;
		pigment+=vec3(.391,.587,.674)*rim+vec3(.724,.629,.413)*gleam;
		strength=COLOR.g*(.821+.311*fine+.341*dust);
	}else if(kind==1){
		float cover=clamp(COLOR.g+.541*fine,.0,1.);
		float rim=clamp(.161+.771*side,.0,1.);
		pigment=mix(vec3(.126,.061,.027),vec3(.731,.494,.253),rim);
		pigment*=.916+dust+.341*fine;
		strength=cover*.976;
	}else{
		bool gouge=kind==2;
		float u=abs(UV.x+.361*fine+.393*dust);
		float width=min(.42,fwidth(UV.x));
		float bevel=1.-smoothstep(.013,.132+.37*width,abs(u-.49));
		float soft=1.-smoothstep(.538,.973,u);
		float chip=sin(UV.y*31.7+grain.g*19.71);
		float rut=clamp(.519*bevel+.096+side*.322+chip*.11,.0,1.);
		pigment=mix(vec3(.156,.071,.037),vec3(.844,.651,.451),rut);
		pigment*=.787+grain.g*.569+.614*fine;
		float worn=sin(point.z*4.183+grain.r*11.34)+cos(point.x*6.37+fine*21.23);
		strength=soft*(gouge?.93:.671)*COLOR.a*(.809+.147*worn);
	}
	ALBEDO=pigment*tint;
	ALPHA=clamp(strength*near_field,.0,.993);
}
