shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, blend_add, depth_draw_never;

uniform sampler2D turbulence : filter_linear_mipmap, repeat_enable;
varying flat int kind;
varying float pulse;
varying float spark;
varying vec3 field;

void vertex(){
	kind=int(floor(COLOR.a*255./16.));
	float offset=VERTEX.z>4.5?4.17:.0;
	float beat=TIME*4.73+offset+sign(VERTEX.x)*2.39;
	pulse=.934+.117*cos(beat)+.073*sin(1.636*beat);
	spark=.0;
	if(kind==0){
		float h=UV.y;
		float phase=beat*1.527+UV.x*18.39;
		VERTEX.x+=h*(.277*sin(phase-2.63*h)+.189*cos(beat)*h);
		VERTEX.y+=h*(.173*cos(phase*.713)+.241*(pulse-.938));
		VERTEX.z+=h*.176*cos(.78*phase+3.83*h);
	}else if(kind==1){
		float r=VERTEX.z>4.5?.779:.896;
		vec3 span=(UV.x-.5)*2.98*r*vec3(1.,0.,0.)+(UV.y-.5)*2.98*r*vec3(0.,1.,0.);
		// The aura centres on the bowl in model space. The four luminous
		// volumes inside it remain solid from the sides as well.
		VERTEX-=span;
		VERTEX+=transpose(mat3(MODELVIEW_MATRIX))*span*pulse;
	}else{
		float lift=fract(.673*TIME+UV.x+offset);
		float turn=TIME*2.116+UV.x*24.23;
		VERTEX+=vec3(.339*sin(turn),1.83,.307*cos(1.87*turn))*lift;
		spark=.91*(1.-lift*lift);
	}
	field=VERTEX;
}

void fragment(){
	if(kind==0){
		float noise=texture(turbulence,field.xy*.657+vec2(field.z,-TIME*.67)).r;
		float hot=1.-smoothstep(.067,1.016,UV.y+.326*noise);
		vec3 tint=mix(vec3(1.,.158,.021),vec3(1.,.751,.259),hot);
		ALBEDO=tint*pulse;
		ALPHA=(1.-smoothstep(.61,1.031,UV.y+.164*(noise-.629)))*.434;
	}else if(kind==1){
		float d=length((UV-.5)*2.);
		float aura=1.-smoothstep(.0,1.,d);
		ALBEDO=vec3(1.,.296,.093);
		ALPHA=aura*aura*pulse*.389;
	}else{
		ALBEDO=vec3(1.,.371,.084);
		ALPHA=spark;
	}
}
