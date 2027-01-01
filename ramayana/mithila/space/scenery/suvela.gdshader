shader_type spatial;
render_mode cull_back, unshaded, shadows_disabled;

// The fold below each landing stretches to meet the ground. Work in
// metres so deep ribs retain the same grain and seams as shallow ledges.
uniform sampler2D mineral : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D clay : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D detail : source_color, filter_linear_mipmap, repeat_enable;
uniform float dusk = 0.;
varying vec3 place;
varying vec3 slope;
varying vec3 local;
varying flat int paint;
varying vec2 sun;

void vertex(){
	paint=int(floor(COLOR.a*(255./16.)));
	local=VERTEX;
	place=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	slope=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 key=normalize(vec3(-.57,mix(.85,.433,dusk),.538));
	sun.x=dot(key,slope);
	sun.y=dot(vec3(.683,.493,-.558),slope);
	if(paint==8){
		VERTEX.x+=.032*sin(1.774*TIME+place.x*.713+place.z*.44);
	}
}

void fragment(){
	vec3 n=normalize(slope);
	vec3 dx=dFdx(place);
	vec3 dy=dFdy(place);
	bool rock=paint==14 || paint==7;
	if(rock){
		vec3 plane=normalize(cross(dx,dy));
		n=dot(plane,n)<0.?-plane:plane;
	}
	float facing=smoothstep(-.441,.97,sun.x);
	vec3 high=mix(vec3(1.121,1.059,.973),vec3(1.239,.893,.711),dusk);
	vec3 low=mix(vec3(.471,.476,.483),vec3(.383,.397,.594),dusk);
	vec3 light=mix(low,high,facing)+vec3(.073,.079,.116)*max(.0,sun.y);
	vec3 surface=COLOR.rgb;
	if(rock){
		vec3 axes=abs(n);
		axes*=axes;
		vec3 at=place*vec3(.337,.471,.337);
		vec3 chip=texture(mineral,at.yz).rgb*axes.x+texture(mineral,at.xz).rgb*axes.y+texture(mineral,at.xy).rgb*axes.z;
		float grain=dot(chip,vec3(.23,.61,.16));
		float level=smoothstep(.317,.91,abs(n.y));
		float ridge=abs(n.z)*abs(n.z);
		vec2 face=mix(vec2(mix(place.z,place.x,ridge),place.y),place.xz,level);
		float grit=texture(clay,face*.631).g-.471;
		vec2 fault=mat2(vec2(.113,-.28),vec2(.39,.067))*face;
		float seams=texture(detail,fault+.137*chip.rb).g;
		float stain=texture(detail,face*.331+.143*chip.rg).g-.312;
		float strata=sin(7.318*place.y+1.127*place.x+.713*place.z+8.372*grain+2.127*seams);
		float veins=smoothstep(.127,.534,seams+.27*stain+.037*strata);
		float height=.015*veins+.017*grain+.003*grit;
		// Perturb the rock planes from the same strata used for colour.
		// This preserves the face slope when an imported neck is stretched.
		vec3 u=cross(dy,n);
		vec3 v=cross(n,dx);
		float area=dot(dx,u);
		vec3 grad=dFdx(height)*u+dFdy(height)*v;
		vec3 bevel=normalize(n-grad*(sign(area)/max(abs(area),.000037)));
		vec3 key=normalize(vec3(-.57,mix(.85,.433,dusk),.538));
		float lit=dot(key,normalize(mix(n,bevel,.58)));
		light=mix(low,high,smoothstep(-.571,.987,lit));
		surface*=.347+.651*grain+.423*grit+.422*veins+.246*stain;
		if(paint==14){
			float moss=smoothstep(.317,.914,max(n.y,0.)*.61+.716*stain+.36*grain-.24*grit);
			surface*=mix(vec3(.962+.067*strata),vec3(.594,.951,.473),moss);
		} else {
			// Leave a readable patch of worn stone at each foothold.
			float edge=smoothstep(.878,1.721,length(local.xz)+.673*grit);
			float roots=smoothstep(.841,1.514,local.x+.771*stain+.422*grit);
			surface*=1.-.23*edge-.249*roots;
		}
	} else if(paint==3){
		surface*=.361+1.127*texture(detail,UV*vec2(.614,.29)).rgb;
	} else if(paint==8){
		light=mix(low,high,.346+.477*abs(sun.x));
		surface*=.937+.089*sin(place.x*8.141+place.y*3.114);
	}
	float ground=smoothstep(-.07,.84,place.y);
	float height=smoothstep(1.,8.3,place.y);
	float ao=.583+.32*ground+.123*height;
	float haze=.397*smoothstep(21.,66.,distance(place,CAMERA_POSITION_WORLD));
	vec3 air=mix(vec3(.827,.797,.731),vec3(.446,.477,.553),dusk);
	ALBEDO=mix(surface*light*ao,air,haze);
}
