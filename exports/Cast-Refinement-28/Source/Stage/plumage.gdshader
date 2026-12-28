shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// UV0 follows the shaft of each vane. UV0.x above 1 selects bill, eye or
// catchlight. Fade high-frequency barbs at distance to avoid flicker.
uniform bool body=false;
uniform bool iridescence=false;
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
	if(iridescence){
        float rim=pow(1.-abs(dot(NORMAL,VIEW)),2.);
        ink+=rim*vec3(.038,.094,.078)+vec3(.033,.0,.053)*smoothstep(.43,.81,abs(NORMAL.y));
    }
    if(body){
        float phase=grain.y*1572.+grain.x*749.+93.*sin(grain.z*27.);
        ink*=1.+.063*sin(phase)*(1.-smoothstep(.75,3.8,fwidth(phase)));
    }else if(UV.x<1.5){
		float u=abs(UV.x-.5)*2.;
		float v=UV.y;
		float combed=v*184.-(18.-7.*v)*u-4.5*u*u;
		float vane=sin(combed+.46*sin(combed*2.39));
		float light=1.-smoothstep(.73,3.6,fwidth(combed));
		float shaft=(1.-smoothstep(.006,.043+fwidth(u),u))*(1.-smoothstep(.67,.96,v));
		float edge=1.-.239*smoothstep(.712,.997,u);
		float fibre=sin(2.93*combed+.31*sin(7.*combed)+8.*u);
		float ember=sin(grain.x*91.7+grain.y*61.3+grain.z*39.9);
		float falloff=.8+.20*smoothstep(.024,.67,v);
		ink*=edge*falloff*(.968+.119*vane*light+.064*(1.-u)+.04*ember+.075*fibre*light);
		ink+=shaft*vec3(.132,.095,.071);
	}
	if(UV.x>4.5){
		float side=smoothstep(.73,1.23,grain.x);
		float phase=mix(grain.y+.371*grain.z,grain.x-.482*grain.z,side);
		float fibre=phase*90.+sin(grain.x*9.3+grain.z*7.14+grain.y*5.73)*2.57;
		float flake=sin(fibre*2.17+cos(fibre*1.667));
		ink*=1.047+.162*sin(fibre)+.107*flake*(1.-smoothstep(.6,3.56,fwidth(fibre)));
	}
	if(UV.x>1.7&&UV.x<2.7){
		float grain_noise=fract(sin(dot(floor(grain*1780.),vec3(64.91,26.13,14.17)))*3823.32)-.5;
		float scratches=sin(grain.x*278.+sin(grain.y*182.)*1.8+grain.z*90.);
		float wear=smoothstep(.295,.434,grain.z);
		float under=smoothstep(-.122,.083,grain.y);
		ink*=vec3(1.-wear*.53,1.-wear*.67,1.-wear*.45)*(.805+.195*under);
		ink+=(grain_noise*.048+scratches*.014)*smoothstep(.14,.27,grain.z);
	}
	if(UV.x>2.7&&UV.x<3.7){
		float ring=mod(atan(grain.y-.084,grain.z-.117)*14.,6.283);
		ink*=.85+.16*sin(ring);
	}
	ALBEDO=ink+sheen;
}
