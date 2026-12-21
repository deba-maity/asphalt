shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;

// Focus is measured from the lens along the view axis. A virtual 24 mm
// gate lets a portrait lens isolate a face while retaining deeper focus
// on the same actor as the camera pulls out to follow their movement.
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depth_buffer : hint_depth_texture, repeat_disable, filter_nearest;
uniform float distance_m = 2.3;
uniform float stop = 1.;
uniform int detail = 2;
void vertex(){
	POSITION=vec4(VERTEX.xy,1.,1.);
}

float plane_offset(vec2 p, vec2 coefficients) {
	float z=textureLod(depth_buffer,p,0.).r;
	return 1.-distance_m*(z*coefficients.x+coefficients.y);
}

void fragment(){
	vec2 p=SCREEN_UV;
	vec2 terms=vec2(INV_PROJECTION_MATRIX[2].w,INV_PROJECTION_MATRIX[3].w);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	terms=vec2(terms.x*2.,terms.y-terms.x);
#endif
	float offset=plane_offset(p,terms);
	float error=max(.0,abs(offset)-.063);
	float focal=.012*PROJECTION_MATRIX[1].y;
	float circle=focal*focal/(.118*max(.15,distance_m-focal));
	float aperture=clamp(circle,.0056,.0153)*stop;
	float radius=min(.0134,aperture*error);
	float pixels=radius*VIEWPORT_SIZE.y;
	vec3 mid=textureLod(frame,p,0.).rgb;
	if(pixels>.41){
		// The circle of confusion stays round even in a wide viewport.
		// Small near-field depth discontinuities must not pick up the
		// bright fabric or skin of an in-focus subject behind the lens.
		int blades=detail>=2?18:9;
		float spread=detail>=2?.246:.319;
		float mip=clamp(log2(max(1.,pixels*spread)),.0,1.91);
		vec2 disc=vec2(.0,radius);
		vec2 pitch=vec2(VIEWPORT_SIZE.y/VIEWPORT_SIZE.x,1.);
		mat2 turn=mat2(vec2(-.737369,.67549),vec2(-.67549,-.737369));
		float total=.71;
		vec3 sum=mid*mid*total;
		for(int i=0;i<18;i++){
			if(i>=blades)break;
			float r=sqrt((float(i)+.45)/float(blades));
			vec2 look=p+disc*pitch*r;
			float sample_plane=plane_offset(look,terms);
			float inside=offset>.0?sample_plane:-sample_plane;
			float cover=smoothstep(-.02,.042+.48*error*r,inside);
			vec3 c=textureLod(frame,look,mip).rgb;
			float highlight=smoothstep(.68,1.,dot(c,vec3(.42,.5,.08)));
			float weight=cover*(1.+highlight*highlight*1.46);
			sum+=c*c*weight;
			total+=weight;
			disc=turn*disc;
		}
		mid=mix(mid,sqrt(sum/total),smoothstep(.41,1.27,pixels));
	}
	ALBEDO=mid;
}
