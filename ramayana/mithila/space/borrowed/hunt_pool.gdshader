shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// Three rain pools. A flash is reflected in one undisturbed surface. The
// real crossing displaces water, making two expanding sets of broken rings.
uniform sampler2D water : filter_linear_mipmap, repeat_enable;
uniform float clock=0.;
uniform float phase=0.;
uniform bool touched=false;
uniform bool image=false;
varying vec3 eye;

void vertex() {
	eye=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float train(vec2 p,float age){
	float d=length(p);
	float edge=d-.46*age;
	float rim=(1.-smoothstep(.004,.031,abs(edge)))*.89;
	rim+=(1.-smoothstep(.003,.021,abs(edge+.09)))*.57;
	return rim*(1.-smoothstep(1.13,1.84,age))*smoothstep(.01,.12,age);
}

void fragment(){
	vec2 ground=(UV-.5)*2.;
	vec2 n=texture(water,ground*.81+vec2(.004,-.007)*clock).rg-.5;
	vec2 p=ground+.047*n;
	float bank=length(p*vec2(1.117,1.014));
	float margin=smoothstep(.619,.934,bank);
	vec3 sight=normalize(eye);
	vec3 normal=normalize(vec3(n.x*.263,1.,n.y*.241));
	float fresnel=pow(1.-clamp(dot(sight,normal),.0,1.),3.);
	vec2 branch=p*vec2(1.391,1.016)+.266*n;
	float leaf=sin(8.47*branch.x+3.461*branch.y+.961*sin(11.*p.y));
	float crown=cos(3.786*branch.y+1.493*branch.x+.941*leaf);
	float sky=smoothstep(-.511,.37,.341*leaf+crown);
	vec3 tone=mix(vec3(.051,.204,.183),vec3(.449,.671,.781),sky*(.516+.417*fresnel));
	tone=mix(tone,vec3(.251,.203,.111),margin*.783);
	tone+=vec3(.156,.161,.083)*(1.-smoothstep(.017,.056,abs(bank-.833)));
	if(image){
		vec2 v=p-vec2(sin(clock*2.3)*.39,.082*sin(clock*2.));
		float patch=1.-smoothstep(.02,.34,length(v*vec2(.61,1.3)));
		float rays=smoothstep(.13,.71,cos(ground.y*33.+n.x*7.2));
		tone+=vec3(1.,.611,.126)*patch*(.79+.87*rays);
	}
	if(touched){
		float pulse=train(p+vec2(.081,-.12),phase)+train(p+vec2(-.123,.097),phase-.27);
		tone+=vec3(.527,.736,.803)*pulse;
	}
	ALBEDO=OUTPUT_IS_SRGB?tone:pow(tone,vec3(2.2));
	ALPHA=.946-.167*margin;
}
