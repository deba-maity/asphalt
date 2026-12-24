shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float evening=0.;
uniform highp sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
varying vec3 point;
varying float section;
varying float soft;
varying float portrait_blur;
varying vec3 axis;
varying vec2 wake;
varying vec3 ray;
void vertex(){
	float k=COLOR.r;
	float id=COLOR.b;
	vec3 p=VERTEX;
	section=id;
	axis=normalize(vec3(p.x,0.,p.z));
	float clock=TIME+k*197.117;
	vec3 side=vec3(-axis.z,0.,axis.x);
	if(id<.25){
		// UV.y measures elapsed time, including the initial outward flow.
		// Corrugations along the sheet run from the lip to the same impact.
		float angle=9.1*UV.y-12.7*clock;
		float a=sin(angle)+.38*sin(2.0*angle+7.2*UV.x);
		p+=axis*.016*a*UV.y+side*.019*UV.y*UV.y*sin(angle*.5);
		wake=vec2(a,k);
	}else if(id>.882){
		float t=fract(2.849*TIME+197.1*k);
		float splash=COLOR.g*6.2831853;
		float radius=(.126+.377*COLOR.a)*t;
		vec3 drift=side*cos(splash)+axis*sin(splash);
		p+=drift*radius+side*(k-.5)*.26;
		p.y+=.613*t*(1.-t)*(.57+.67*COLOR.a);
		p.y-=.04*t;
		wake=vec2(t,k);
	}else{
		wake=vec2(sin(clock),k);
	}
	// The transparent sheets draw after the portrait lens. Broaden their
	// penumbra and suppress sparkling details as the lens closes in.
	soft=smoothstep(2.64,3.37,PROJECTION_MATRIX[1][1])*smoothstep(4.,9.,distance(CAMERA_POSITION_WORLD,MODEL_MATRIX[3].xyz));
	// The court's portrait lens can be close to an instance origin even
	// when the moving sheet itself is several metres behind the actor.
	float axial=-(MODELVIEW_MATRIX*vec4(p,1.)).z;
	float portrait=smoothstep(4.38,5.66,abs(PROJECTION_MATRIX[1][1]))*smoothstep(1.91,2.94,axial);
	portrait_blur=portrait;
	soft=max(soft,portrait);
	if(id<.25)p+=side*(UV.x-.5)*(.23+.043*portrait)*soft;
	VERTEX=p;
	point=(MODEL_MATRIX*vec4(p,1.)).xyz;
	ray=CAMERA_POSITION_WORLD-point;
}
void fragment(){
	vec3 eye=normalize(ray);
	float speed=UV.y*.669-TIME;
	float thread=sin(46.3*speed+59.1*UV.x+29.7*wake.y);
	float hair=sin(36.7*UV.x+3.7*speed+.72*thread);
	float shine=.5+.5*sin(82.7*speed+hair+6.41*wake.y);
	vec3 blue=vec3(.316,.649,.664);
	vec3 pearl=vec3(1.,.987,.849);
	vec3 water=blue;
	float alpha=.0;
	if(section<.25){
		float rim=pow(1.-abs(dot(axis,eye)),2.);
		float border=smoothstep(.0,.134,min(UV.x,1.-UV.x));
		float streak=smoothstep(.224,.982,.61*hair+.53*thread+.217*shine);
		float bead=smoothstep(.913,.993,shine)*max(.0,hair);
		water=mix(blue,pearl,.28+.22*rim+.396*streak+.3*bead);
		float foam=smoothstep(.937,1.,UV.y);
		water=mix(water,pearl,.751*foam);
		alpha=(.267+.312*streak+.24*shine+.21*foam+.108*rim)*border;
		alpha*=.87+.13*wake.x;
		// Feather both ends as well as the left and right of the stream.
		float edge_falloff=smoothstep(.0,.072,min(UV.y,1.-UV.y));
		float sheet=.828+.093*cos(7.11*UV.y-1.75*TIME)+.059*wake.x;
		float blur=mix(.317,.365*sheet*edge_falloff,portrait_blur)*pow(max(.0,sin(3.14159*UV.x)),1.76);
		alpha=mix(alpha,blur,soft);
		water=mix(water,vec3(.614,.784,.734),soft*.936);
		if(portrait_blur>.0){
			// The sheet is transparent and drawn after the lens. Close
			// to an opaque rim, fade its contribution by the portion of
			// the aperture occupied by the nearer solid. Otherwise the
			// crisp depth test redraws the edge of a defocused bowl.
			vec2 terms=vec2(INV_PROJECTION_MATRIX[2].w,INV_PROJECTION_MATRIX[3].w);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
			terms=vec2(terms.x*2.,terms.y-terms.x);
#endif
			float depth_z=dot(ray,INV_VIEW_MATRIX[2].xyz);
			vec2 pitch=vec2(VIEWPORT_SIZE.y/VIEWPORT_SIZE.x,1.)*.0103;
			vec2 disc=vec2(.983,.184);
			mat2 turn=mat2(vec2(-.737369,.67549),vec2(-.67549,-.737369));
			float cover=.0;
			for(int j=0;j<16;j++){
				float r=sqrt((float(j)+.5)*.0625);
				float z=textureLod(scene_depth,SCREEN_UV+disc*pitch*r,.0).r;
				cover+=smoothstep(.002,.019,(terms.x*z+terms.y)*depth_z-1.);
				disc=turn*disc;
			}
			float blocked=smoothstep(.018,.391,cover*.0625);
			float width=smoothstep(.049,.391,abs(dot(axis,eye)));
			alpha*=mix(1.,(.287+.653*width)*(1.-.961*blocked),portrait_blur);
		}
	}else if(section<.63){
		float pulse=sin(UV.y*19.64-6.7*TIME+.9*wake.x);
		water=mix(blue,pearl,.641+.283*pulse);
		alpha=(1.-smoothstep(.0,.952,UV.y))*(.419+.258*pulse+.054*thread);
	}else if(section<.87){
		water=mix(blue,pearl,.338+.182*hair+.116*shine);
		alpha=.72;
	}else{
		float mask=1.-smoothstep(.18,.47,length(UV-vec2(.5)));
		water=pearl;
		alpha=mask*(1.-wake.x*wake.x)*.84;
	}
	if(section>.25)alpha*=1.-mix(.874,.951,portrait_blur)*soft;
	ALBEDO=water*mix(vec3(1.),vec3(.53,.617,.791),evening);
	ALPHA=alpha*(1.-smoothstep(28.,49.,length(ray)));
}
