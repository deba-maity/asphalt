shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

varying vec3 ember;
varying vec3 local_position;

void vertex(){
	vec3 sun=normalize(vec3(-.36,.73,.56));
	vec3 normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	float key=dot(normal,sun);
	vec3 pigment=OUTPUT_IS_SRGB?pow(max(COLOR.rgb,vec3(.0)),vec3(.4545)):COLOR.rgb;
	ember=pigment*mix(vec3(.541,.486,.5),vec3(1.26,1.197,1.09),smoothstep(-.65,.92,key));
	if(UV.x<1.3){
		ember+=pigment*max(.0,-key)*vec3(.41,.442,.2);
		VERTEX.y+=sin(TIME*4.73+VERTEX.z*6.84)*.024*UV.y;
	}
	local_position=VERTEX;
}

void fragment(){
	vec3 dye=ember;
	if(UV.x<1.3){
		float edge=abs(UV.x-.5);
		dye*=1.11-.46*edge+.048*sin(47.*(UV.y-.263*edge));
		dye+=vec3(.147,.12,.081)*(1.-smoothstep(.0,.035,edge));
	}else{
		vec3 p=local_position;
		float grove=(p.x+.418*p.z)*101.+sin(p.y*6.26+p.x*14.2)*2.343;
		dye*=.971+.117*sin(grove)+.081*sin(grove*2.76+sin(grove*.42));
	}
	ALBEDO=dye;
}
