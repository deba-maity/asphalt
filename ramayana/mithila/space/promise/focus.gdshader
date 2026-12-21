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
uniform bool altar = false;
uniform sampler2D plume : filter_linear, repeat_enable;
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
	// Measure each ray's closest approach to the altar in world space.
	// Only the background behind the plume is refracted. The couple can
	// pass between the lens and the fire without swimming in the heat.
	float smoke=.0;
	float incandescence=.0;
	if(altar && stop>.01){
		vec2 plane=(p*2.-1.)*vec2(INV_PROJECTION_MATRIX[0].x,INV_PROJECTION_MATRIX[1].y);
		vec3 ray=mat3(INV_VIEW_MATRIX)*vec3(plane,-1.);
		vec3 eye=CAMERA_POSITION_WORLD-vec3(.0,.604,-1.25);
		float centre=-dot(eye.xz,ray.xz)/max(.02,dot(ray.xz,ray.xz));
		float depth=distance_m/max(.00001,1.-offset);
		vec3 pass=eye+ray*centre;
		if(centre>.41 && depth>centre-.17 && dot(pass.xz,pass.xz)<.86 && pass.y>.0 && pass.y<2.51){
			float h=pass.y;
			float column=smoothstep(.0,.163,h)*(1.-smoothstep(.861,2.51,h));
			float visible=smoothstep(centre-.169,centre+.073,depth);
			float time=TIME-.631*h;
			float draft=.071*sin(4.81*time)+.037*sin(7.08*time-1.7*h);
			vec2 flow=vec2(.124*h+draft*min(1.,h),.056*sin(time*2.13)*h);
			vec2 drift=pass.xz-flow;
			drift-=ray.xz*dot(drift,ray.xz)/max(.02,dot(ray.xz,ray.xz));
			float w=.173+.164*h;
			float span=exp(-dot(drift,drift)/(w*w));
			vec2 field=vec2(dot(pass.xz,INV_VIEW_MATRIX[0].xz)-draft,h-.601*TIME);
			float wave=textureLod(plume,field*vec2(.937,.533),0.).r-.5;
			float wisp=textureLod(plume,field*vec2(1.931,.81)+wave*.476+vec2(.226,.142*TIME),0.).r-.5;
			float extent=column*span*visible;
			float steam=smoothstep(-.216,.238,wave+.471*wisp+.082);
			smoke=extent*steam*(.125+.104*smoothstep(.62,1.47,h));
			incandescence=1.-smoothstep(.214,1.474,h);
			float shimmer=extent*incandescence*min(1.,PROJECTION_MATRIX[1].y*.34/centre);
			vec2 next=p+vec2(wisp*2.41,wave*1.14)*.0037*shimmer;
			float cover=plane_offset(next,terms);
			float visible_behind=smoothstep(centre-.12,centre+.05,distance_m/max(.00001,1.-cover));
			p=mix(p,next,visible_behind);
		}
	}
	float error=max(.0,abs(offset)-.063);
	float focal=.012*PROJECTION_MATRIX[1].y;
	float circle=focal*focal/(.118*max(.15,distance_m-focal));
	float aperture=clamp(circle,.0056,.0153)*stop;
	// Let the foreground retain some recognizable detail in the
	// over-the-shoulder angle. Saturate gradually at the far end.
	float raw=aperture*error;
	float limit=offset<.0?.0081:.00957;
	float radius=raw*limit*inversesqrt(raw*raw+limit*limit);
	float pixels=radius*VIEWPORT_SIZE.y;
	vec3 mid=textureLod(frame,p,0.).rgb;
	if(pixels>.41){
		// The circle of confusion stays round even in a wide viewport.
		// Small near-field depth discontinuities must not pick up the
		// bright fabric or skin of an in-focus subject behind the lens.
		// Match the footprint of a sample to the spacing on its ring.
		// A fixed mip ceiling leaves copies of hard edges on large screens.
		int blades=detail>=2?16:8;
		float spread=detail>=2?.59:.71;
		float mip=clamp(log2(max(1.,pixels*spread)),.0,3.46);
		vec2 disc=vec2(.0,radius);
		vec2 pitch=vec2(VIEWPORT_SIZE.y/VIEWPORT_SIZE.x,1.);
		mat2 turn=mat2(vec2(-.737369,.67549),vec2(-.67549,-.737369));
		vec3 centre=textureLod(frame,p,mip*.81).rgb;
		float total=1.33;
		vec3 sum=centre*centre*total;
		for(int i=0;i<16;i++){
			if(i>=blades)break;
			float r=sqrt((float(i)+.64)/float(blades));
			vec2 look=p+disc*pitch*r;
			float sample_plane=plane_offset(look,terms);
			float inside=offset>.0?sample_plane:-sample_plane;
			float cover=smoothstep(.012,.084+.48*error*r,inside);
			vec3 c=textureLod(frame,look,mip).rgb;
			float highlight=smoothstep(.68,1.,dot(c,vec3(.42,.5,.08)));
			float weight=cover*(1.+highlight*highlight*1.24)*(1.13-.59*r*r);
			sum+=c*c*weight;
			total+=weight;
			disc=turn*disc;
		}
		mid=mix(mid,sqrt(sum/total),smoothstep(.41,1.53,pixels));
	}
	// Separate the family from the bride and groom, who face the
	// light of the altar. Preserve the brighter lamps and gold thread
	// as the diffuse light falls off toward the cooler arcade.
	if (altar) {
		float luma=dot(mid,vec3(.299,.587,.114));
		float edge=smoothstep(.185,.817,offset);
		float falloff=edge*(1.-smoothstep(.643,.94,luma));
		vec3 ambience=mix(vec3(.719,.78,.886),vec3(.871,.857,.878),luma);
		mid=mix(mid,mix(mid,vec3(luma),.128)*ambience,falloff);
		mid+=vec3(.016,.022,.036)*falloff;
		vec3 ash=mix(vec3(.49,.521,.608),vec3(.994,.56,.257),incandescence);
		mid=mix(mid,ash,smoke);
	}
	ALBEDO=mid;
}
