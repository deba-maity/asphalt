shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// UV0 follows the shaft of each vane. UV0.x above 1 selects bill, eye or
// catchlight. Fade high-frequency barbs at distance to avoid flicker.
varying vec3 pigment;
varying vec3 sheen;
varying vec3 grain;
void vertex() {
	grain=VERTEX;
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 sun=normalize(vec3(-.36,.73,.56));
	vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 view=normalize(CAMERA_POSITION_WORLD-p);
	float light=smoothstep(-.51,.87,dot(n,sun));
	float rim=pow(1.-clamp(abs(dot(n,view)),.0,1.),3.5);
	float spec=pow(max(.0,dot(normalize(view+sun),n)),UV.x>2.5?81.:21.);
	// GLTF vertex colours are linear. The compatibility renderer expects
	// sRGB output from an unshaded surface.
	vec3 dye=OUTPUT_IS_SRGB?pow(max(COLOR.rgb,vec3(.0)),vec3(.4545)):COLOR.rgb;
	pigment=dye*mix(vec3(.583,.552,.574),vec3(1.19,1.094,.98),light);
	sheen=vec3(1.,.864,.67)*(rim*.084*light+spec*(UV.x>2.5?.42:.038));
	if(UV.x>3.5&&UV.x<4.5)pigment=vec3(1.);
}

void fragment() {
	vec3 ink=pigment;
	if(UV.x<1.5){
		float u=abs(UV.x-.5)*2.;
		float v=UV.y;
		float combed=v*184.-(18.-7.*v)*u-4.5*u*u;
		float vane=sin(combed+.46*sin(combed*2.39));
		float light=1.-smoothstep(.73,3.6,fwidth(combed));
		float shaft=(1.-smoothstep(.006,.043+fwidth(u),u))*(1.-smoothstep(.67,.96,v));
		float edge=1.-.239*smoothstep(.712,.997,u);
		ink*=edge*(.987+.147*vane*light+.08*(1.-u));
		ink+=shaft*vec3(.132,.095,.071);
	}
	if(UV.x>4.5){
		float side=smoothstep(.73,1.23,grain.x);
		float phase=mix(grain.y+.371*grain.z,grain.x-.482*grain.z,side);
		float fibre=phase*90.+sin(grain.x*9.3+grain.z*7.14+grain.y*5.73)*2.57;
		float flake=sin(fibre*2.17+cos(fibre*1.667));
		ink*=1.047+.162*sin(fibre)+.107*flake*(1.-smoothstep(.6,3.56,fwidth(fibre)));
	}
	ALBEDO=ink+sheen;
}
