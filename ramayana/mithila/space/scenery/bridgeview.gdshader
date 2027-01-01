shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

uniform sampler2D rock : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D timber : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D earth : source_color, filter_linear_mipmap, repeat_enable;
uniform float evening=.924;
varying vec3 point;
varying vec3 eye;
varying vec3 normal;
varying flat int layer;

void vertex(){
	layer=int(floor(COLOR.a*255./16.));
	point=VERTEX;
	if(layer==6 && point.y>1.89){
		// Peg bindings stay fixed while the loose ends lift in the wind.
		float free_end=smoothstep(.0,.73,UV.x);
		VERTEX.z+=free_end*.104*sin(8.279*UV.x+TIME*4.87+point.z);
		VERTEX.y+=free_end*.064*cos(11.21*UV.x+TIME*6.331);
	}else if(layer==9){
		float sway=smoothstep(2.08,2.316,point.y);
		VERTEX.x+=sway*.036*cos(5.61*TIME+point.z*1.38);
		VERTEX.y+=sway*.061*sin(6.73*TIME+point.z*1.28);
	}
	normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	eye=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
	vec3 n=normalize(normal);
	vec3 v=normalize(eye);
	vec3 light=normalize(vec3(-.411,.374,.836));
	vec3 paint=COLOR.rgb;
	float d=length(eye);
	vec3 gold=vec3(.983,.431,.137);
	vec2 tile=floor(point.xz/vec2(2.042,2.729)+vec2(.5,.0));
	vec2 offset=fract(tile*vec2(.493,.317)+tile.yx*vec2(.283,.591));
	float stone=texture(rock,point.xz*.291+point.y*.184+offset).g;
	vec2 wall=vec2(.714*point.x+.63*point.z,point.y-.741*point.z+.644*point.x);
	float dust=texture(earth,wall*.923+.347*stone+offset.yx).g;
	float grain=texture(timber,vec2(point.x*1.12,point.z*.153+point.y*.397)).g;
	float scatter=clamp((stone-.43)*1.819+(dust-.421)*1.734,-.31,.284);
	float glow=.0;
	float post=abs(point.x)-4.871;
	float near=mod(point.z,2.729)-1.3645;
	float gap=length(vec2(post,near));
	float beacon=1.-smoothstep(.417,1.516,gap);
	if(layer==11){
		float worn=smoothstep(.17,.541,stone+.344*(dust-.381));
		float crust=mix(.872,1.037,worn);
		paint*=crust*(.932+scatter+.107*offset.x);
		paint*=mix(.573,1.,smoothstep(.22,1.16,point.y));
		paint*=mix(vec3(1.,1.,1.),vec3(.681,.823,.491),smoothstep(4.116,5.116,abs(point.x)+.74*scatter));
	}else if(layer==3){
		paint*=.673+.71*grain+.437*scatter;
	}else if(layer==9){
		float fire=sin(TIME*6.371+point.z+point.x)+.517*sin(TIME*11.42+point.z*2.427);
		glow=.86+.096*fire;
		paint*=mix(vec3(.81,.47,.211),vec3(.96,.891,.496),smoothstep(2.019,2.291,point.y));
	}else if(layer==0){
		paint*=1.+.37*scatter;
	}
	vec3 blue=mix(vec3(.68,.767,.839),vec3(.414,.483,.656),evening);
	vec3 warm=mix(vec3(1.11,1.06,.927),vec3(.837,.792,.886),evening);
	float facing=smoothstep(-.193,.834,dot(n,light)+.297*scatter);
	vec3 lit=paint*mix(blue,warm,facing);
	if(point.y<=1.31){
		vec2 cast=vec2(post+.054,near+.129);
		float shadow=1.-smoothstep(.081,.393,length(cast*vec2(1.,.641)));
		lit*=1.-.71*shadow;
		float pulse=1.+.137*sin(TIME*4.611+point.z);
		float shine=pow(max(.0,dot(v,reflect(-light,n))),18.);
		lit+=vec3(.124,.142,.189)*shine*(.431+scatter);
		lit+=gold*beacon*beacon*(.193+scatter*.146)*pulse;
	}
	lit+=gold*glow;
	vec3 air=mix(vec3(.694,.799,.786),vec3(.362,.259,.402),evening);
	ALBEDO=mix(lit,air,smoothstep(17.,66.,d));
}
