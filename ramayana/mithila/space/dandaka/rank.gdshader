shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec3 sash=vec3(1.);
uniform vec3 copper=vec3(1.);
varying vec3 finish;
varying vec3 shine;
varying vec3 local_position;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-p);
	vec3 sun=normalize(vec3(-.36,.73,.56));
	vec3 dye=OUTPUT_IS_SRGB?pow(max(COLOR.rgb,vec3(.0)),vec3(.4545)):COLOR.rgb;
	float gold=1.-step(1.5,UV.x);
	float silk=step(1.5,UV.x)*(1.-step(2.5,UV.x));
	float facing=smoothstep(-.46,.96,dot(n,sun));
	float rim=pow(clamp(1.-abs(dot(n,eye)),.0,1.),3.);
	float flash=pow(max(.0,dot(normalize(eye+sun),n)),mix(19.,51.,gold));
	finish=dye*mix(vec3(1.),copper,gold)*mix(vec3(1.),sash,silk);
	// Only the dressed ranks have a dyed sash. Weapons and offerings
	// keep their original metals even when they share this shader.
	if(length(sash-vec3(1.))>.01){
		float issue=fract(sin(float(INSTANCE_ID)*77.151+2.68)*13548.23);
		vec3 madder=mix(vec3(.61,.73,.96),vec3(1.082,.92,.81),issue);
		finish*=mix(vec3(1.),madder,silk);
		finish*=mix(vec3(1.),mix(vec3(.71,.58,.47),vec3(.934,.88,.83),fract(issue*4.296)),gold);
	}
	finish*=mix(vec3(.473,.443,.449),vec3(1.112,1.05,.972),facing);
	shine=vec3(1.,.837,.56)*(rim*.095*facing+flash*(.024+.496*gold));
	local_position=VERTEX;
}

void fragment(){
	float wrap=sin(local_position.x*77.+local_position.z*52.+local_position.y*4.21);
	float grain=sin(wrap*3.74+local_position.y*154.);
	vec3 dye=finish;
	if(UV.x<2.5)dye*=.928+.087*wrap+.036*grain;
	if(UV.x>2.5&&UV.x<3.5)dye*=.93+.066*grain;
	ALBEDO=dye+shine;
}
