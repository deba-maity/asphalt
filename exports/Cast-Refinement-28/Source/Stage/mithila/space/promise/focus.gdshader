shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;

// Focus is measured from the lens along the view axis. A virtual 24 mm
// gate lets a portrait lens isolate a face while retaining deeper focus
// on the same actor as the camera pulls out to follow their movement.
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform highp sampler2D depth_buffer : hint_depth_texture, repeat_disable, filter_nearest;
uniform float distance_m = 2.3;
uniform float stop = 1.;
uniform int wedding_portrait=0;
uniform bool palace_portrait=false;
uniform vec3 garden5=vec3(.0);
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
    if((wedding_portrait>0 || palace_portrait) && offset>.0){
        float extra=smoothstep(.142,.73,offset);
        limit=mix(limit,wedding_portrait==2?.0154:.0156,extra);
        raw*=1.+(wedding_portrait==2?.562:.762)*extra;
    }
	float radius=raw*limit*inversesqrt(raw*raw+limit*limit);
	bool portrait_lens=detail==2 && (wedding_portrait>0 || palace_portrait);
	if(portrait_lens){
		// Off the focal plane, converge smoothly on one aperture per
		// layer. A separate radius at every leaf or bracelet otherwise
		// preserves a hard outline inside the blurred image.
		float far_radius=wedding_portrait==1?.0146:(palace_portrait?.0208:.0182);
		float near_radius=wedding_portrait==2?.0114:.00342;
		float far_field=smoothstep(.131,.461,abs(offset));
		float lens=(offset>.0 ? far_radius : near_radius)*min(1.,stop);
		radius=mix(radius,lens,far_field);
	}
	float pixels=radius*VIEWPORT_SIZE.y;
	vec3 mid=textureLod(frame,p,0.).rgb;
	if(portrait_lens && pixels<1.16){
		// Reconstruct narrow features along the local contour. Blend
		// across it only at a one-pixel cusp or an isolated glint.
		vec2 texel=1./VIEWPORT_SIZE;
		vec3 east=textureLod(frame,p+vec2(texel.x,0.),0.).rgb;
		vec3 west=textureLod(frame,p-vec2(texel.x,0.),0.).rgb;
		vec3 north=textureLod(frame,p+vec2(.0,texel.y),0.).rgb;
		vec3 south=textureLod(frame,p-vec2(.0,texel.y),0.).rgb;
		vec3 y=vec3(.299,.587,.114);
		vec2 gradient=vec2(dot(east-west,y),dot(north-south,y));
		vec3 local=(east+west+north+south)*.25;
		float brightness=dot(mid,y);
		float impulse=dot(mid-local,y);
		float slope=length(gradient);
		float contour=smoothstep(.037,.211,max(.83*slope,1.19*abs(impulse)));
		if(contour>.008){
			vec2 tangent=vec2(-gradient.y,gradient.x)*texel/max(.001,slope);
			vec3 along=textureLod(frame,p-.627*tangent,0.).rgb+textureLod(frame,p+.627*tangent,0.).rgb;
			vec3 far_along=textureLod(frame,p-1.417*tangent,0.).rgb+textureLod(frame,p+1.417*tangent,0.).rgb;
			float kink=smoothstep(.034,.194,abs(impulse)-.114*slope);
			float speck=smoothstep(.106,.277,-impulse-.162*slope);
			vec3 resolved=along*.346+far_along*.154;
			vec3 target=mix(resolved,local,.192+.501*kink+.199*speck);
			mid=mix(mid,target,contour*(.615+.146*kink+.064*speck));
		}
		// A filament narrower than one pixel may cover one sample but
		// none of its neighbours. Test the two darkest neighbours to
		// distinguish that tip from a continuous brow or lash margin.
		if(brightness<.43 && impulse<-.011){
			vec2 a=vec2(dot(east,y),dot(west,y));
			vec2 b=vec2(dot(north,y),dot(south,y));
			vec2 lo=min(a,b);
			vec2 hi=max(a,b);
			float first=min(lo.x,lo.y);
			float second=min(max(lo.x,lo.y),min(hi.x,hi.y));
			float tip=smoothstep(.009,.055,first-brightness);
			float nib=smoothstep(.023,.081,second-brightness);
			float correction=min(.073,-impulse*(.547*tip+.19*nib));
			float floor_luma=brightness+correction*(1.-smoothstep(.258,.43,brightness));
			float current=dot(mid,y);
			float remaining=clamp((floor_luma-current)/max(.001,dot(local,y)-current),.0,.773);
			mid=mix(mid,local,remaining);
		}
	}
	// Focus follows the subject. Backdrop colour, by contrast, follows
	// the fraction of aperture rays reaching that backdrop. At the
	// shoulder and flower edges the two values must stay independent.
	float lens_offset=offset;
	float backdrop_fraction=1.;
	if(pixels>.41){
		// The circle of confusion stays round even in a wide viewport.
		// Small near-field depth discontinuities must not pick up the
		// bright fabric or skin of an in-focus subject behind the lens.
		// Match the footprint of a sample to the spacing on its ring.
		// A fixed mip ceiling leaves copies of hard edges on large screens.
		int blades=detail>=2?17:8;
		float spread=detail>=2?.657:.71;
		if(portrait_lens){
			// Matching the footprint to the aperture keeps motion stable.
			// A short-focus sample does not need the full background disc.
			blades=pixels<3.7?10:41;
			spread=pixels<3.7?.69:.576;
		}
		float mip=clamp(log2(max(1.,pixels*spread)),.0,wedding_portrait>0?4.3:4.73);
		vec2 disc=vec2(.0,radius);
		vec2 pitch=vec2(VIEWPORT_SIZE.y/VIEWPORT_SIZE.x,1.);
		bool paired=portrait_lens && pixels>=2.13;
		if(paired){
			// Interleave a small change of aperture angle across the
			// sensor so thin gold edges cannot produce repeated copies.
			// A static phase avoids shimmer on a still camera.
			float phase=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))))-.5;
			float angle=phase*(palace_portrait?.54:.871);
			disc=radius*vec2(sin(angle),cos(angle));
		}
		mat2 turn=mat2(vec2(-.737369,.67549),vec2(-.67549,-.737369));
		vec3 centre=textureLod(frame,p,portrait_lens?mip:mip*.81).rgb;
		if(!portrait_lens && (wedding_portrait==2 || palace_portrait) && offset>.0){
			mip+=.366*smoothstep(.17,.63,offset);
			centre=textureLod(frame,p,mip).rgb;
		}
		float broad=portrait_lens?smoothstep(.139,.355,abs(offset))*smoothstep(1.03,3.64,pixels):.0;
		float total=portrait_lens?mix(.89,.17,broad):1.33;
		vec3 sum=centre*centre*total;
		float far_weight=offset>.0?total:.0;
		float depth_sum=max(.0,offset)*total;
		for(int i=0;i<41;i++){
			if(i>=blades)break;
			float r=sqrt((float(i)+.64)/float(blades));
			vec2 look=p+disc*pitch*r;
			float sample_plane=plane_offset(look,terms);
			float inside=offset>.0?sample_plane:-sample_plane;
			float cover=smoothstep(.012,.084+.48*error*r,inside);
			if(portrait_lens){
				// A focused eye, hairline or sleeve blocks the far field.
				// A defocused near silhouette can softly overlap it.
				cover=mix(cover,smoothstep(.07,.176,abs(inside)),broad);
			}
			vec3 c;
			if(paired){
				// Integrate the width of each sample as well as its
				// centre, even when a WebGL target has only one mip.
				vec2 span=vec2(-disc.y,disc.x)*pitch*.116;
				c=.5*(textureLod(frame,look+span,mip).rgb+textureLod(frame,look-span,mip).rgb);
			}else{
				c=textureLod(frame,look,mip).rgb;
			}
			float highlight=smoothstep(.68,1.,dot(c,vec3(.42,.5,.08)));
			float weight=cover*(1.+highlight*highlight*1.24)*(1.13-.59*r*r);
			sum+=c*c*weight;
			total+=weight;
			// Filter atmospheric colour by the same aperture as light.
			// Reject depths in front of the focal layer from that mean.
			far_weight+=step(.0,sample_plane)*weight;
			depth_sum+=max(.0,sample_plane)*weight;
			disc=turn*disc;
		}
		mid=mix(mid,sqrt(sum/total),smoothstep(.41,1.53,pixels));
		if(portrait_lens){
			// Normalize depth over distant samples only. Fade their
			// colour grade by coverage across defocused foreground edges.
			float far_average=depth_sum/max(.001,far_weight);
			float far_fraction=far_weight/total;
			offset=mix(max(offset,.0),far_average,broad);
			backdrop_fraction=mix(1.,far_fraction,broad);
		}
	}
	// Separate the family from the bride and groom, who face the
	// light of the altar. Preserve the brighter lamps and gold thread
	// as the diffuse light falls off toward the cooler arcade.
	if (altar) {
		float luma=dot(mid,vec3(.299,.587,.114));
		float edge=smoothstep(.185,.817,offset);
		float falloff=backdrop_fraction*edge*(1.-smoothstep(.643,.94,luma));
		vec3 ambience=mix(vec3(.719,.78,.886),vec3(.871,.857,.878),luma);
		mid=mix(mid,mix(mid,vec3(luma),.128)*ambience,falloff);
		mid+=vec3(.016,.022,.036)*falloff;
        if(wedding_portrait>0){
            float depth_falloff=backdrop_fraction*(1.-smoothstep(.5,.89,luma))*smoothstep(.3,1.26,offset);
            mid*=mix(vec3(1.),vec3(.789,.807,.873),depth_falloff);
        }
		vec3 ash=mix(vec3(.49,.521,.608),vec3(.994,.56,.257),incandescence);
		mid=mix(mid,ash,smoke);
        if(wedding_portrait==2){
            float backdrop=backdrop_fraction*smoothstep(.21,.91,offset);
            float soft_luma=dot(mid,vec3(.295,.581,.124));
            vec3 palette=mix(vec3(.064,.064,.081),mid,vec3(.923,.914,.893));
            mid=mix(mid,palette,backdrop*(1.-smoothstep(.39,.814,soft_luma)));
        }
	}
    if(palace_portrait) {
        float behind=backdrop_fraction*smoothstep(.135,.62,offset);
        float avg=dot(mid,vec3(.293,.596,.111));
        vec3 garden=mix(vec3(avg),mid,.8)*vec3(.891,.907,.958);
        garden+=vec3(.014,.032,.046)*(1.-smoothstep(.14,.72,avg));
        mid=mix(mid,garden,behind);
    }
    if(portrait_lens){
        // A little diffuse light from the brightest parts of the aperture.
        // The focus distance makes the effect strongest at the live face,
        // without a painted or screen-anchored highlight.
        vec3 reflected=mix(textureLod(frame,p,2.45).rgb,mid,smoothstep(.057,.251,abs(lens_offset)));
        float bright=dot(reflected,vec3(.293,.596,.111));
        float level=dot(mid,vec3(.293,.596,.111));
        float at_focus=1.-smoothstep(.056,.27,abs(lens_offset));
        float spill=smoothstep(.52,.91,bright)*(.31+.69*at_focus);
        vec3 veil=palace_portrait?vec3(.043,.039,.025):vec3(.092,.063,.041);
        mid+=veil*spill*reflected*(1.-mid*.88);
        // Keep the daylight arcade cool and the warm figures distinct
        // from the falloff under the trees and at the edge of the pavilion.
        float away=backdrop_fraction*smoothstep(.12,.67,offset);
        float soft=1.-smoothstep(.41,.873,level);
        vec3 shade=palace_portrait?vec3(.118,.078,.04):vec3(.143,.112,.071);

        vec3 twilight25=palace_portrait ? vec3(.253,.509,.641) : vec3(.437,.539,.659);
        mid*=mix(vec3(1.),twilight25,away*soft*.76);
        mid+=vec3(.21,.093,.033)*away*smoothstep(.45,.83,level);
        mid*=1.-shade*soft*away;
        if(palace_portrait){
            vec3 sight25=normalize(mat3(INV_VIEW_MATRIX)*vec3((p*2.-1.)*vec2(INV_PROJECTION_MATRIX[0].x,INV_PROJECTION_MATRIX[1].y),-1.));
            float air25=pow(max(0.,dot(sight25,normalize(vec3(-.818,.215,-.724)))),20.);
            float veil25=pow(max(0.,dot(sight25,normalize(vec3(-.947,.13,-.55)))),55.);
            float leaves25=max(0.,mid.g-.5*(mid.r+mid.b));
            vec3 shaft25=vec3(.912,.561,.269)*air25*.185+vec3(.56,.39,.15)*veil25*.117;
            mid+=away*shaft25*(1.-mid);
            mid+=away*(vec3(.231,.112,.048)*smoothstep(.44,.91,bright)+leaves25*vec3(.347,.206,.058));
        }
        mid=mix(mid,vec3(level),.035*away*soft);
        if(palace_portrait) {
            float distance5=smoothstep(.15,.55,offset)*backdrop_fraction;
            vec3 grad5=mix(vec3(.559,.721,.757),vec3(1.,.911,.679),smoothstep(.159,.893,level));
            mid*=mix(vec3(1.),grad5,garden5.x*distance5);
            float back5=smoothstep(.41,.891,level);
            vec2 pos5=(p-vec2(garden5.z,.84))*vec2(1.,.735);
            float wash5=exp(-dot(pos5,pos5)*3.39);
            vec3 rose5=vec3(1.,.532,.179)*(.266*wash5+.131*back5)+vec3(.038,.012,.025);
            mid+=rose5*garden5.y*distance5*(1.-mid*.819);
        }
        float black=1.-smoothstep(.116,.43,level);
        mid+=vec3(-.008,.001,.009)*black;
        mid+=vec3(.019,.019,.016)*at_focus*mid*(1.-level);
        mid=mix(mid,mid*mid*(3.-2.*mid),(palace_portrait?.026:.065)*at_focus);
        // One output code of static dither suppresses 8-bit banding.
        float q=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.00583715,-.06711056))));
        mid+=vec3((q-.5)*.68/255.);
    }
    ALBEDO=mid;
}
