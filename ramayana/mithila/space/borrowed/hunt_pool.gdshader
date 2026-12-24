shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// Three rain pools. A flash is reflected in one undisturbed surface. The
// real crossing displaces water, making two expanding sets of broken rings.
uniform sampler2D water : source_color, filter_linear_mipmap, repeat_enable;
uniform float clock=0.;
uniform float phase=0.;
uniform bool touched=false;
uniform bool image=false;

float train(vec2 p,float age){
	float d=length(p);
	float edge=d-.46*age;
	float rim=(1.-smoothstep(.004,.031,abs(edge)))*.89;
	rim+=(1.-smoothstep(.003,.021,abs(edge+.09)))*.57;
	return rim*(1.-smoothstep(1.13,1.84,age))*smoothstep(.01,.12,age);
}

void fragment(){
	vec2 ground=(UV-.5)*2.;
	vec2 n=texture(water,ground*.61+vec2(.018,-.037)*clock).rg-.5;
	vec2 p=ground+.054*n;
	float bank=length((p+sin(ground*11.)*.024)*vec2(1.08,.96));
	float fill=1.-smoothstep(.79,.97,bank);
	float sky=texture(water,p*.41+vec2(.01,-.048)*clock).r;
	vec3 tone=mix(vec3(.185,.256,.278),vec3(.53,.71,.757),sky);
	tone+=vec3(.14,.098,.057)*(1.-smoothstep(.03,.17,abs(bank-.84)));
	if(image){
		vec2 v=p-vec2(sin(clock*2.3)*.39,.082*sin(clock*2.));
		float patch=1.-smoothstep(.02,.34,length(v*vec2(.61,1.3)));
		float rays=smoothstep(.13,.71,cos(ground.y*33.+n.x*7.2));
		tone+=vec3(1.,.611,.126)*patch*(.79+.87*rays);
	}
	if(touched){
		float pulse=train(p+vec2(.081,-.12),phase)+train(p+vec2(-.123,.097),phase-.27);
		tone+=vec3(.74,.912,.951)*pulse;
	}
	ALBEDO=OUTPUT_IS_SRGB?tone:pow(tone,vec3(2.2));
	ALPHA=.93*fill;
}
