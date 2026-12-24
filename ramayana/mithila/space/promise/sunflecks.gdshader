shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;

uniform highp sampler2D depth_buffer:hint_depth_texture,repeat_disable,filter_nearest;
uniform sampler2D light_field:repeat_disable,filter_linear;
uniform sampler2D clouds:source_color,repeat_enable,filter_linear_mipmap;
uniform float span=192.;
uniform float night=0.;
uniform bool forest=false;
uniform bool film=false;
uniform vec4 bride_head = vec4(0.);
uniform int taps=8;
uniform vec2 channels[3];
#include "res://mithila/space/kosala/chamber.gdshaderinc"
uniform float curtain_dusk=0.;

void vertex(){
	POSITION=vec4(VERTEX.xy,1.,1.);
}

// The map stores both occlusion and crown height in sun space. Trace the
// visible air in front of the opaque scene. Roofs, arms, moving actors
// and sword hilts all clip the light at their own depths.
vec2 sun_space(vec3 p){
	return vec2(.5)+(p.xz+vec2(.49,-.76)*p.y)/span;
}
float canopy(vec2 uv,float h){
	vec2 cover=textureLod(light_field,uv,0.).rg;
	float top=12.4*cover.g/max(.157,cover.r);
	return cover.r*(1.-smoothstep(.36*top,top+1.,h));
}
float mist(vec3 p){
	float edge=256.;
	for(int j=0;j<3;j++){
		edge=min(edge,max(channels[j].x-p.z,p.z-channels[j].y));
	}
	float v=sin(.24*p.x+.32*p.z+.36*TIME)+.415*cos(.67*p.x+.143*p.z-TIME*.148);
	return (1.-smoothstep(-2.,3.21,edge+v))*exp(-max(.0,p.y)*(.946+.25*v))*(.828+.319*v);
}


// All surfaces in the scene use the same depth in metres, including the
// hand-painted materials. The pitch of a pixel is taken from the current
// projection so a focus pull or quality change does not change the scale.
float read_z(vec2 uv,vec2 conversion){
	float z=textureLod(depth_buffer,uv,0.).r;
	return 1./max(1.e-5,z*conversion.x+conversion.y);
}
// Compare horizons in opposed directions. On a flat plane the two
// contributions cancel, even for raking views along the paving. Use
// metre offsets, not mesh normals, so broad low-poly cheeks stay smooth.
float horizon_angle(vec2 uv_s,vec2 conv,float z,float width,float radius){
	float dz=z-read_z(uv_s,conv);
	float fade=1.-smoothstep(radius*.51,radius*1.24,abs(dz));
	float a=dz*inversesqrt(dz*dz+width*width);
	// Ignore distant foreground occluders, but retain the receding slope
	// behind a silhouette so it cannot be outlined on the far side.
	return min(a,a*fade);
}

vec2 local_light(vec2 centre,vec3 at,vec3 dir,vec2 pitch,vec2 uv,vec2 conv,vec3 toward){
	float z=-at.z;
	float pixel=z*abs(pitch.y);
	float radius=clamp(pixel*38.,.058,.46);
	float footprint=clamp(radius/pixel,6.,54.);
	float occult=0.;
	vec2 axis=vec2(.976,.218);
	const mat2 turn=mat2(vec2(-.363,.9318),vec2(-.9318,-.363));
	int count=taps<10?4:7;
	float weight=1./float(count);
	for(int k=0;k<7;k++){
		if(k>=count)break;
		float s=(float(k)+.6)*weight;
		vec2 off=round(axis*(2.+footprint*s*s));
		float metre=length(off)*pixel;
		float a=horizon_angle(centre+off*uv,conv,z,metre,radius);
		float b=horizon_angle(centre-off*uv,conv,z,metre,radius);
		occult+=max(0.,a+b-.129);
		axis=turn*axis;
	}
	float ao=clamp(occult*weight*.764,0.,.32);
	// March towards the dominant source for local cast shadows. Reject
	// remote surfaces. Let the existing shadow projection take over at
	// the far end of the ray or when the occluder leaves the picture.
	float reach=clamp(49.*pixel,.058,.386);
	vec3 end=at+toward*reach;
	vec2 uv_ray=(end.xy/max(.02,-end.z)-dir.xy)*uv/pitch;
	float border=max(abs(centre.x-.5),abs(centre.y-.5));
	float visible=1.-smoothstep(.42,.5,border);
	float weight_cast=0.;
	for(int j=0;j<6;j++){
		float t=(float(j)+.75)/6.;
		t*=t;
		float z_s=mix(z,-end.z,t);
		float gap=z_s-read_z(centre+uv_ray*(t*(-end.z)/z_s),conv);
		float bias=max(pixel*2.46,reach*.041);
		float occ=smoothstep(bias,bias*2.41,gap)*(1.-smoothstep(.35,.64,gap/reach));
		weight_cast+=occ*(1.-t*t);
	}
	return vec2(ao,visible*smoothstep(.23,2.84,weight_cast));
}

// Project the moving cumulus layer along the same direction as the tree
// shadows. The painted cloud map encodes blue sky even in overcast regions.
// The blue/red difference recovers gaps in the clouds, including edges
// whose underside is dark. Keep the field fixed in the landscape.
float cloud_cover(vec3 place){
	vec2 q=place.xz+vec2(.49,-.76)*place.y;
	vec2 uv=vec2(dot(q,vec2(.00293,-.00231)),dot(q,vec2(.00339,.00427)));
	uv.x+=.385+.00136*TIME;
	uv.y=.288+sin(uv.y*6.283+.0056*TIME)*.148;
	vec3 sky_tint=textureLod(clouds,uv,4.35).rgb;
	return 1.-smoothstep(.055,.461,sky_tint.b-sky_tint.r);
}

// Integrate the air inside a chamber up to the first solid surface.
// Diffraction through the carved screens broadens with the distance from
// the wall. Luminous air next to a flame does not pass through actors.
vec4 chamber_air(vec3 eye,vec3 ray,float distance_m,float jitter) {
	vec3 tint=mix(vec3(1.,.816,.514),vec3(.373,.535,.88),curtain_dusk);
	float exposure=mix(.058,.029,curtain_dusk);
	float step_m=min(12.,distance_m)/float(taps);
	float mist=0.;
	float spill=0.;
	for(int i=0;i<12;i++){
		if(i>=taps)break;
		float d=(float(i)+.36+.28*jitter)*step_m;
		vec3 k=eye+ray*d;
		float x=k.x-chamber_lights.x;
		vec2 window=k.zy+vec2(-.636,.283)*(x+6.153);
		float pane=abs(fract((window.x+.492)/3.109+.5)-.5);
		float mask=1.-smoothstep(.21,.448,pane);
		float fret=.5+.5*cos(11.63*window.x)*cos(10.08*window.y);
		float leaf=mask*(.31+.69*fret)*(1.-smoothstep(2.7,3.78,window.y));
		float passage=smoothstep(.38,1.63,d)*(1.-smoothstep(4.78,5.53,abs(window.x)));
		mist+=leaf*passage*(1.-smoothstep(-.9,6.78,x));
		vec3 lamp=to_lamp(k,x<0.?-1.:1.);
		float spread=.16+dot(lamp,lamp);
		spill+=.053/(spread*spread);
	}
	float slant=dot(ray,normalize(vec3(-.77,.23,-.49)));
	float veil=min(.24,step_m*mist*exposure*(1.12+.51*slant));
	float gold=min(.143,step_m*spill*chamber_lights.w*.61*flame_phase(.14,TIME));
	float back=smoothstep(2.1,10.,distance_m)*.053;
	return vec4(tint*(veil+back)+vec3(1.,.516,.161)*gold,veil+back+.43*gold);
}

void fragment(){
	float z=textureLod(depth_buffer,SCREEN_UV,0.).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	z=z*2.-1.;
#endif
	vec4 view=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
	vec3 eye=CAMERA_POSITION_WORLD;
	vec3 delta=mat3(INV_VIEW_MATRIX)*view.xyz;
	float d=length(delta)/max(.00001,view.w);
	vec3 ray=normalize(delta);
	// This pass is blended after the lens. A sharp depth test here used
	// to draw silhouettes and the petal shadows over defocused colours.
	// Use the same eye plane, measured along the optical axis. Evaluate
	// distant haze at its mean depth, keeping the near skin in full detail.
	float defocused=0.;
	if(taps>=10 && bride_head.w>.5){
		vec3 forward=-INV_VIEW_MATRIX[2].xyz;
		float eye_plane=dot(bride_head.xyz-eye,forward);
		float axial=max(.01,d*dot(ray,forward));
		float portrait=film && night>.65 ? smoothstep(3.38,3.79,abs(PROJECTION_MATRIX[1][1])) : smoothstep(4.87,5.83,abs(PROJECTION_MATRIX[1][1]));
		portrait*=smoothstep(.6,1.04,eye_plane)*(1.-smoothstep(2.48,3.02,eye_plane));
		float relative_depth=1.-eye_plane/axial;
		defocused=portrait*smoothstep(.069,.258,abs(relative_depth));
		float far_field=portrait*smoothstep(.205,.487,relative_depth);
		d=mix(d,(eye_plane+5.98)/max(.65,dot(ray,forward)),far_field);
	}
	vec3 point=eye+ray*d;
	vec2 p=sun_space(point);
	float wind=sin(dot(point.xz,vec2(.442,.731))+TIME*.903);
	float bend=sin(dot(point.xz,vec2(1.049,-1.378))+TIME*1.697);
	float cover=canopy(p+vec2(.082*wind+.031*bend,.034*wind+.045*bend)/span,point.y);
	float dusk=clamp(night,0.,1.);
	float shade=cover*smoothstep(.026,.38,point.y)*(1.-smoothstep(3.,6.5,point.y));
	shade*=smoothstep(1.03,3.07,d)*(1.-smoothstep(15.,34.,d))*(1.-.846*dusk);
	shade*=film?.177:.347;
	float cloud=cloud_cover(point)*(1.-smoothstep(40.,76.,d))*(1.-dusk);
	float tree_filter=1.-smoothstep(.14,.88,cover);
	float edge_gap=tree_filter*(1.-cloud);
	float ground_weight=smoothstep(1.78,5.6,d);
	float soft_shadow=cloud*(.107+.191*ground_weight);
	shade=1.-(1.-shade)*(1.-soft_shadow);
	// Reconstruct the coefficients once. Compatibility uses the full GL
	// depth range even on the reversed-Z path.
	vec2 conversion=vec2(INV_PROJECTION_MATRIX[2].w,INV_PROJECTION_MATRIX[3].w);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	conversion=vec2(conversion.x*2.,conversion.y-conversion.x);
#endif
	vec2 offset_px=1./VIEWPORT_SIZE;
	vec2 slope=2.*vec2(INV_PROJECTION_MATRIX[0].x,INV_PROJECTION_MATRIX[1].y)*offset_px;
	float contact=0.;
	float penumbra=0.;
	if(d<16. && defocused<.998){
		vec3 lamp=normalize(vec3(-.77,.35,-.54));
		if(film && dusk>.65)lamp=normalize(vec3(.0,.79,-1.25)-point);
		vec3 direct=normalize(mix(vec3(-.45314,.70926,.54179),lamp,dusk));
		vec3 key=mat3(VIEW_MATRIX)*direct;
		vec2 occ=local_light(SCREEN_UV,view.xyz/view.w,view.xyz,slope,offset_px,conversion,key);
		float lens=1.-smoothstep(.36,.86,abs(INV_PROJECTION_MATRIX[1].y));
		float weight=1.-smoothstep(6.9,16.,d);
		weight*=1.-lens*smoothstep(2.3,5.1,d);
		weight*=1.-defocused;
		// Keep a softer penumbra at the animated face and jewellery.
        // The short horizon rays otherwise pick up the gold nose hoop
        // and earrings a second time in the facial occlusion.
        vec3 delta_head=point-bride_head.xyz;
        delta_head.y*=.766;
        float nearby=1.-smoothstep(.111,.199,length(delta_head));
        weight*=1.-.91*nearby*bride_head.w;
        contact=occ.x*weight*.83;
		penumbra=occ.y*weight*(.129-.033*dusk)*(1.-shade);
	}
	float facing=max(0.,dot(ray,normalize(vec3(-.49,mix(1.,.137,dusk),.76))));
	float arc=facing*facing;
	float len=min(31.,d);
	float step_m=len/float(taps);
	float j=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
	float shafts=0.;
	float fringes=0.;
	float ground=0.;
	float openings=0.;
	float presence=0.;
	float canopy_light=0.;
	float previous=0.;
	for(int i=0;i<12;i++){
		if(i>=taps)break;
		float t=(float(i)+.31+.36*j)*step_m;
		vec3 q=eye+ray*t;
		float direct=1.-canopy(sun_space(q),q.y);
		float particle=(1.-smoothstep(2.7,7.21,q.y))*smoothstep(.15,3.65,t);
		shafts+=direct*direct*particle;
		// Integrate short paths under the nearest overhanging branches.
		// Clear sky alone cannot make a shaft. Attenuate a patch of clear
		// air by the amount of adjacent canopy this ray traverses.
		float near_air=particle*(1.-smoothstep(5.6,16.,t));
		float shadow=1.-direct;
		float raylet=smoothstep(.369,.883,direct);
		presence+=shadow*near_air;
		openings+=raylet*near_air;
		canopy_light+=abs(raylet-previous)*near_air;
		previous=raylet;
		// Short bright passages through the crown where visibility
		// alternates between solid foliage and open sky.
		fringes+=direct*(1.-direct)*particle*(1.-smoothstep(9.,21.,t));
		if(forest)ground+=mist(q);
	}
	float sun=shafts*step_m*(forest?.0078:.0039)*(.38+.71*arc+1.68*arc*arc);
	sun+=fringes*step_m*(forest?.063:.044)*(.64+.79*arc);
	float bordering=smoothstep(.19,2.87,presence*step_m);
	float islands=bordering*min(6.,step_m*(.71*openings+.226*canopy_light));
	float shafts_light=islands*(.013+.011*arc)*(1.-.84*dusk)*(1.-.769*cloud);
	if(film)shafts_light*=.521;
	sun*=(1.-.79*dusk)*(1.-.68*cloud);
	sun+=shafts_light;
	float low=ground*step_m*(.0078+.008*dusk);
	float air=(forest?.00319:.00227)*min(61.,d)*smoothstep(4.,18.,d);
	float proximity=smoothstep(1.54,5.68,d);
	vec3 fog=mix(vec3(.504,.675,.831),vec3(.25,.312,.463),dusk);
	vec3 light=mix(vec3(1.,.846,.526),vec3(.964,.521,.217),dusk);
	vec3 scattered=fog*(air+low)+light*sun;
	// The portion of a shaft that falls beside a branch scatters warm
	// light, with a cool reflected fill from the sky in the shadow.
	scattered+=vec3(.223,.097,-.046)*shafts_light;
	float patch=ground_weight*(1.-smoothstep(8.,23.,d));
	float dancing=smoothstep(.14,.89,cover)*(1.-dusk)*patch;
	shade+=dancing*(film?.042:.093)*(1.-shade);
	// Blue return on overcast planes next to the warm pools of sunlight.
	float pool=edge_gap*ground_weight*(1.-dusk)*(1.-smoothstep(16.,39.,d));
	scattered+=pool*vec3(.027,.016,.002);
	if(chamber_lights.w>.0) {
		vec4 volume=chamber_air(eye,ray,d,j);
		// No tree shadows or river fog in the palace.
		sun=volume.a;
		air=0.;
		low=0.;
		pool=0.;
		shade=0.;
		scattered=volume.rgb;
		proximity=1.;
	}
	// The broad sky fill is visible through the stop. Fine canopy
	// shadows must not be resolved a second time over the lens output.
	shade*=1.-.58*defocused;
	float blocked=1.-(1.-contact)*(1.-penumbra)*(1.-shade);
	vec3 indirect=vec3(.042,.088,.137)*shade+vec3(.048,.070,.104)*penumbra+vec3(.030,.018,.012)*contact;
	float veil=min(.45,(air+low+sun+.016*pool)*proximity);
	float alpha=veil+(1.-veil)*blocked;
	ALBEDO=(scattered*proximity+indirect*(1.-veil))/max(.0001,alpha);
	ALPHA=min(.72,alpha);
}
