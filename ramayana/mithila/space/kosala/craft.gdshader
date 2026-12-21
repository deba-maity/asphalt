shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform float dusk=0.;
uniform bool walls=false;
uniform bool curtains=false;
uniform vec3 pigment=vec3(1.);
uniform sampler2D bark : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D fabric : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 tint;
varying vec3 sparkle;
varying vec3 local;
varying flat float kind;

void vertex(){
	if(curtains){
		float loose=(1.-smoothstep(.0,1.17,VERTEX.y))+.38*sin(3.14159*clamp((VERTEX.y-1.39)/1.89,.0,1.));
		VERTEX.z+=loose*(.123*sin(2.462*TIME+VERTEX.x*2.33)+.037*cos(5.117*TIME-VERTEX.x*1.66));
	}
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-p);
	vec3 sun=normalize(vec3(-.36,.73,.56));
	kind=floor(COLOR.a*8.+.5);
	local=VERTEX;
	vec3 gold=vec3(1.,.76,.41);
	float metal=float(kind==2.);
	float key=smoothstep(-.54,.85,dot(sun,n));
	float rim=pow(1.-abs(dot(n,eye)),3.);
	vec3 colour=COLOR.rgb;
	if (kind==4.) colour*=pigment;
	float occlusion=.72+.28*smoothstep(-.09,.69,VERTEX.y);
	vec3 day=mix(vec3(.45,.397,.379),vec3(1.28,1.2,1.093),key)+max(.0,n.y)*.085;
	vec3 lamp=vec3(.39,.4,.56)+max(.0,dot(sun,n))*vec3(.73,.51,.257);
	tint=colour*mix(day,lamp,dusk)*occlusion;
	float glitter=pow(max(.0,dot(normalize(eye+sun),n)),mix(12.,59.,metal));
	sparkle=gold*((.036+.53*metal)*glitter+(.084+.15*metal)*rim*key);
	if(kind==7.){
		float film=pow(clamp(1.-abs(dot(eye,n)),.0,1.),2.);
		tint=colour*(.49+key*.78);
		sparkle=vec3(.082,.067,.064)*film*key+vec3(.13,.102,.098)*glitter;
	}
	if(kind==6.){tint=colour*1.41;sparkle=gold*.23;}
	if(kind==5.){
		VERTEX.y+=.014*sin(local.z*2.8+TIME*8.);
		tint=vec3(.79,.854,.82);
	}
}

void fragment(){
	vec3 c=tint;
	vec2 uv=local.xz*vec2(.79,.51)+local.y*vec2(.098,.861)+local.x*vec2(.12,.11);
	if(kind==1.||kind==2.){
		float vein=texture(bark,uv*vec2(1.23,.477)).g;
		c*=.783+min(.48,vein*.913);
	}
	if(kind==8.){
		vec2 stone=vec2(.31*local.x+.463*local.z,.717*local.y+.026*local.x);
		float erosion=texture(bark,stone*vec2(.944,.891)).g;
		float grit=texture(bark,stone.yx*2.917).r;
		float vein=smoothstep(.64,.985,sin(stone.y*17.6+1.151*grit-.73*erosion));
		c*=.683+erosion*.63+grit*.193+vein*.124;
	}
	if(kind==4.)c*=.889+.205*texture(fabric,uv*vec2(2.45,3.62)).r;
	if(kind==7.){
		// Strands combed from the hairline to a tied knot, faded in the distance.
		float arc=atan(local.x,local.z+.042)+local.y*5.2;
		float phase=arc*171.+sin(arc*5.+local.y*107.);
		float strand=(1.-smoothstep(.53,3.4,fwidth(phase)))*cos(phase);
		c*=.82+.43*texture(bark,uv*vec2(12.,3.1)).r+.136*strand;
	}
	if(kind==3.){
		c*=.79+.41*texture(fabric,uv).r;
	}
	if(walls){
		// Deep eaves, the inner wall and the strip of sun from the doorway.
		float floor_level=1.-smoothstep(.06,.41,local.y);
		float entrance=(1.-smoothstep(.32,.92,abs(local.x-.19+.194*local.z)))*smoothstep(.13,1.86,local.z);
		float shade=mix(1.-.37*smoothstep(1.37,2.26,local.y),.57+entrance*.42,floor_level);
		c*=shade;
	}
	ALBEDO=c+sparkle;
}
