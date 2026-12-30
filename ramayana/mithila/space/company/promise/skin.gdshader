shader_type spatial;
uniform bool lanka=false;
uniform bool barefoot=false;
uniform bool lotus_plate=false;
render_mode unshaded, cull_back;
#include "res://mithila/space/company/promise/dermis.gdshaderinc"

uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D contact : filter_linear_mipmap, repeat_disable;
uniform sampler2D hands : filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool paint_hands=false;
uniform bool shade_throat=false;
uniform bool fitted_necklace=false;
uniform bool simple_neckline=false;
uniform float night_arms=0.;
uniform vec3 diya_point=vec3(.0);
uniform float lamp_strength=1.;
uniform vec3 court_colour=vec3(1.);
uniform float rose=0.;
uniform vec3 complexion=vec3(1.);
uniform float relief_strength=0.;
uniform mat4 companion;


#include "res://mithila/space/company/promise/videha_skin.gdshaderinc"

float pad_shadow(vec4 pad, vec3 position, vec3 normal) {
	vec3 toward=pad.xyz-position;
	float reach=max(.0003,length(toward));
	float separation=1.-smoothstep(pad.w*.69,pad.w*2.22,reach);
	return separation*smoothstep(-.27,.854,dot(toward,normal)/reach);
}
uniform vec3 wardrobe = vec3(1.,0.,0.);
varying vec3 point;
varying vec3 view_direction;
varying vec3 macro_normal;
varying vec3 tangent_axis;
varying vec3 bi_axis;

void vertex() {
	point = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	view_direction = CAMERA_POSITION_WORLD-point;
	macro_normal = MODEL_NORMAL_MATRIX*NORMAL;
	illumination=actor_light(point,normalize(macro_normal),1.);
	if(companion[0].w>.0 && COLOR.b>.01 && (!fitted_necklace || COLOR.g>.001)){
		vec3 n=normalize(macro_normal);
		float palm=pad_shadow(companion[3],point,n);
		float tips=max(pad_shadow(companion[0],point,n),pad_shadow(companion[1],point,n));
		tips=max(tips,pad_shadow(companion[2],point,n));
		illumination*=1.-vec2(.51,.54)*max(tips,.83*palm);
	}
	tangent_axis = MODEL_NORMAL_MATRIX*TANGENT;
	bi_axis = MODEL_NORMAL_MATRIX*BINORMAL;
}

// A small bridal lotus on the hand chart. The UVs stay in the palm's
// rest coordinates when the fingers fold, so the dye bends with the skin.
// Bridal lotus stamped in hand-chart millimetres. The wrist stays clear.
float bridal_lotus(vec2 uv, float palm, float pixel){
	vec2 q=uv*vec2(192.,230.4)-mix(vec2(64.,45.),vec2(90.,43.),palm);
	float radius=length(q);
	float theta=atan(q.y,q.x+.00001);
	float lobe=.5+.5*cos(theta*8.);
	float petal=10.1+5.7*lobe;
	float aa=clamp(.67*pixel,.36,3.8);
	float ring=abs(radius-6.07)-.77;
	float outline=abs(radius-petal)-.84;
	float bud=radius-3.36;
	float satellite=length(vec2(radius-19.03,6.25*sin(theta*4.)))-1.31;
	float pollen=length(vec2(radius-13.72,6.57*cos(theta*4.)))-.99;
	float stem=length(vec2(q.y+2.5*sin(q.x*.173),2.4*sin(.547*(q.x+18.8))))-1.03;
	float chain=max(stem,max(q.x+21.,-q.x-32.6));
	float motif=min(min(min(bud,ring),min(outline,satellite)),min(chain,pollen));
	float flower=1.-smoothstep(-aa,aa,motif);
	float fine=1.-smoothstep(1.16,5.35,pixel);
	float stamp=1.-smoothstep(4.-aa,6.+aa,radius);
	float ink=mix(stamp,flower,fine);
	vec2 d=uv*vec2(192.,230.4)-vec2(62.,44.);
	float along=d.x+smoothstep(17.,34.,-d.y)*14.;
	float finger=1.-smoothstep(32.,43.,abs(d.y+2.7));
	float tips=smoothstep(84.,91.,along);
	// Distances along the five digits are in millimetres on the rest hand.
    // Two fine mehndi bands echo the central lotus. Filter them as their
    // projected width approaches a pixel during the offer.
    vec2 mm=uv*vec2(192.,230.4);
    float end_x=157.+18.*smoothstep(16.,27.,mm.y)+7.*smoothstep(36.,48.,mm.y)-7.4*smoothstep(57.,68.,mm.y);
    float thumb=(1.-smoothstep(107.,122.,mm.x))*smoothstep(76.,89.,mm.y);
    float gap=mix(end_x-mm.x,dot(vec2(109.,102.)-mm,vec2(.817,.577)),thumb);
    float digit=max(smoothstep(103.,119.,mm.x),thumb*smoothstep(69.,91.,mm.x));
    float join=min(abs(gap-22.8)-.88,abs(gap-18.5)-.676);
    float trace=1.-smoothstep(-aa,aa,join);
    float pad=1.-smoothstep(10.-aa,14.1+aa,gap);
    float henna=(.116+.447*pad+.284*trace*fine)*digit*(.62+.38*palm);
    return clamp(ink*(.817+.182*palm)+max(finger*.155*tips,henna),.0,1.);
}

void fragment() {
	vec3 n = normalize(macro_normal);
	vec3 v = normalize(view_direction);
	vec3 rgb = texture(pigment,UV).rgb*complexion;
	// Alpha carries height on the rest neck. It stays put as the head
	// tilts down or turns, including on the low detail browser model.
	float neck = (neck_tone.r>.0 ? 1.-COLOR.a : .0);
	rgb = mix(rgb,neck_tone,neck);
	vec3 grain = texture(relief,UV).rgb;
	// The princes carry garment-specific contact in a separate torso chart.
	// Keep fine skin grain while easing the old painted pectoral ridges.
	float tailored = (shade_throat || lanka) && COLOR.g<.001 ? clamp(-UV2.y,.0,1.) : .0;
	vec3 detail = texture(pores,UV*20.712).rgb-.5;
	vec2 slope = .92*detail.xy;
	vec3 plane = n;
	vec3 dx = dFdx(point);
	vec3 dy = dFdy(point);
	vec3 along = cross(dy,n);
	vec3 across = cross(n,dx);
	float det = dot(dx,along);
	float inverse_area = sign(det)/max(1.e-10,abs(det));
	if (relief_strength>.0) {
		// The archer atlas stores derivatives of height in metres per
		// UV unit. Use the moving surface so a turning forearm and its
		// mirrored chart receive the light from the same world direction.
		vec2 gradient = (grain.rg-vec2(.50196))*1.57618;
		vec3 change = (dot(gradient,dFdx(UV))*along + dot(gradient,dFdy(UV))*across)*inverse_area;
		// The clavicle normal is already part of the skinned mesh. Fade
		// the chest treatment over its upper boundary and limit the
		// gradient where the moving arm folds into the rib cage.
		float amount=relief_strength*smoothstep(.04,.32,dot(n,v));
		amount*=1.-.872*tailored;
		amount*=1.-smoothstep(.012,.63,neck);
		vec3 gradient_m=amount*change;
		float length_sq=dot(gradient_m,gradient_m);
		float radius=.183;
		plane=normalize(n-gradient_m*radius*inversesqrt(radius*radius+length_sq));
		// Narrow furrows collect less skylight even on the shaded arm.
		float fold = (grain.b-.50196)*amount;
		rgb *= 1.+.156*fold+.043*min(fold,.0);
		rgb += vec3(.018,.003,.001)*abs(fold);
	} else {
		slope += .39*(grain.rg*2.-1.);
	}
	// Both sides of the head joint use the geometric normal and the
	// same oil layer. Ease out the atlas texture in the upper throat.
	float collar=smoothstep(.43,.985,neck);
	slope*=1.-collar;
	vec3 normal = normalize(plane+tangent_axis*slope.x+bi_axis*slope.y);
	float occlusion=dot(wardrobe,texture(contact,UV).rgb);
 if(simple_neckline && COLOR.g<.001)occlusion=max(occlusion,.941);
	// Offset the imprint of the old necklace only under the new settings.
	if (wedding_fire && fitted_necklace && COLOR.g < .001) {
		occlusion=mix(occlusion,max(occlusion,.907),clamp(-UV2.y,.0,1.));
	}
	// The shoulder and neck can use the second chart outside the
	// hands. Scatter some fill light into the upper edge of the arm
	// crease. Keep the contact underneath the arm and collar intact.
	if (relief_strength>.0) {
		float mask=1.-step(.003,COLOR.g);
		float fill=mask*max(.75*UV2.x,.31*UV2.y);
		occlusion+=max(.0,.75-occlusion)*fill;
	}
	occlusion=mix(occlusion,UV2.x,tailored);
	float access=mix(occlusion,.90,smoothstep(.014,.795,neck));
	if(shade_throat && neck>.0 && occluders[1].w>.0) {
		access*=mix(1.,throat_light(point,n),smoothstep(.015,.49,neck));
	}
	// Low-frequency pigmentation breaks up large bare shoulders. Keep
	// it off the collar (shared with the head) and the painted fingers.
	vec3 tone=texture(pores,UV*4.26).rgb-.5;
	float patch_weight=(1.-neck)*(1.-.87*COLOR.g);
	float relief_mix=patch_weight*(tone.z+.5*detail.z);
	rgb+=vec3(.074,.035,.019)*relief_mix;
	rgb*=1.+(.211*dot(normal-plane,DAY_KEY)+.082*detail.z)*(1.-collar);
	float oil=mix(.334+.15*detail.z+.216*relief_mix,.354,collar);
	float thin=.0;
	if(paint_hands){
		vec2 du=dFdx(UV2);
		vec2 dv=dFdy(UV2);
		if(COLOR.g>.005){
			float inside=1.-smoothstep(.36,.64,COLOR.r);
			vec4 back=textureGrad(hands,UV2,du,dv);
			vec4 palm=textureGrad(hands,UV2+vec2(0.,.5),du,dv);
			vec4 relief_map=mix(back,palm,inside);
			float blend=COLOR.g*smoothstep(.011,.23,dot(v,n));
			float nail=blend*clamp((relief_map.a-.125)/.875,0.,1.);
			// The two sides share the same rest projection. Recover the
			// gradient on the moving surface, including bent fingertips.
			vec2 gradient=(relief_map.rg-.5)*vec2(.116,.127);
			vec3 perturb=dot(gradient,du)*along+dot(gradient,dv)*across;
			perturb*=inverse_area;
			normal=normalize(normal+perturb*blend*.89);
			float emphasis=(relief_map.b-.5)*blend;
			rgb*=1.+emphasis*mix(.637,.374,inside);
			rgb+=vec3(.058,.042,.047)*inside*blend;
			rgb+=vec3(.083,.067,.079)*nail;
			rgb+=vec3(.136,.206,.225)*max(emphasis,0.)*nail;
			oil+=nail*1.38;
			if(rose>.0) {
				float tip=smoothstep(.601,.914,UV2.x);
				float warm=blend*rose*mix(.23,1.,max(tip,.67*inside));
				rgb*=vec3(1.,1.-.163*warm,1.-.109*warm);
				rgb+=vec3(.073,.019,.035)*warm;
				oil+=.67*rose*nail;
				if(rose>.90){
					float pixel=max(length(du*vec2(192.,230.4)),length(dv*vec2(192.,230.4)));
					float stain=bridal_lotus(UV2,inside,pixel)*blend*(1.-nail);
					rgb=mix(rgb,rgb*vec3(.587,.28,.263),stain*.78);
                    rgb=mix(rgb,vec3(.492,.051,.058),nail*.846);
				}
			}
			thin=.052*COLOR.b;
		}
	}
	if(rose>.0) {
		float sole=rose*smoothstep(.58,.92,UV2.y);
		rgb*=vec3(1.,1.-.156*sole,1.-.074*sole);
		rgb+=vec3(.064,.016,.029)*sole;
	}
	ALBEDO = dermis(rgb,n,plane,normal,v,point,access,oil,thin,TIME,INV_VIEW_MATRIX[0].xyz);
    if(rose>.72) {
        vec3 source=normalize(v-.51*INV_VIEW_MATRIX[0].xyz+.65*INV_VIEW_MATRIX[1].xyz);
        vec3 key=vec3(.658,.612,.576)+vec3(.416,.43,.451)*smoothstep(-.51,1.03,dot(normal,source));
        ALBEDO=mix(ALBEDO,rgb*key*(.832+.168*access),.38*(1.-collar));
        vec3 left=normalize(v-.656*INV_VIEW_MATRIX[0].xyz+.554*INV_VIEW_MATRIX[1].xyz);
        vec3 bounce=normalize(v+1.34*INV_VIEW_MATRIX[0].xyz+.164*INV_VIEW_MATRIX[1].xyz);
        vec3 throat=videha_throat(point,n,v,left,bounce);
        float temple=pow(sat(dot(n,normalize(v+left))),9.);
        float transition=smoothstep(.045,.812,neck);
        float narrow=1.-smoothstep(.57,.92,neck);
        throat+=vec3(.034,.031,.028)*temple*narrow;
        throat+=vec3(.057,.054,.047)*(tone.z+.4*detail.z)*narrow;
        // Feather the collar reflection across the neck, which is skinned
        // independently of the separate head mesh.
        float clavicle=sat(dot(n,normalize(left+vec3(.0,.75,.0))));
        float notch=4.*transition*(1.-transition);
        vec3 stem=vec3(.049,.041,.033)*notch*clavicle;
        ALBEDO=mix(ALBEDO,throat,transition)+stem;
        if(wedding_fire && fitted_necklace && COLOR.a>.821) {
            // The upward-facing palm picks up light from the canopy. On the
            // outside of the forearm the lower edge faces the fire instead.
            vec3 world_up=vec3(0.,1.,0.);
            float up=dot(normal,world_up);
            float backlit=sat(dot(normal,normalize(-.54*v+1.094*INV_VIEW_MATRIX[0].xyz+.443*world_up)));
            vec3 lamp=normalize(wick_at(point,TIME));
            float torch=smoothstep(-.024,.964,dot(normal,lamp));
            float grazing=pow(1.-sat(dot(normal,v)),2.27);
            float smooth_key=smoothstep(-.45,.75,up);
            float veil_contact=smoothstep(.11,.82,access);
            float layer=smoothstep(.821,.989,COLOR.a)*(.463+.537*veil_contact);
            float glow=pow(sat(dot(normal,normalize(v+world_up*.724-INV_VIEW_MATRIX[0].xyz*.067))),13.);
            vec3 hue=mix(vec3(.844,.781,.772),vec3(1.026,1.018,1.019),smooth_key);
            vec3 soft=ALBEDO*hue+vec3(.061,.038,.031)*glow;
            soft+=vec3(.265,.082,.026)*(torch*.323+.29*torch*grazing+.79*backlit*grazing);
            soft+=vec3(.05,.036,.031)*grazing*smooth_key;
            // A warm, diffuse return passes through the raised fingers.
            float hand=COLOR.g*pow(sat(dot(-v,lamp)),1.65);
            soft+=vec3(.117,.038,.012)*hand*(.57+.61*grazing);
            ALBEDO=mix(ALBEDO,soft,layer);
        }
        if(fitted_necklace && !wedding_fire) {
             float shoulder=smoothstep(.39,.982,COLOR.a);
             float near_light=pow(sat(dot(normal,normalize(-.731*INV_VIEW_MATRIX[0].xyz+.81*INV_VIEW_MATRIX[1].xyz+.533*v))),2.);
             ALBEDO*=mix(vec3(1.),mix(vec3(.909,.916,.949),vec3(1.084,1.03,.971),near_light),shoulder);
        }
        // Local visibility from the nearest necklace beads and gold thread.
        // COLOR.g belongs to the hand chart. The neck has its own alpha band.
        if(!simple_neckline && fitted_necklace && COLOR.g<.001 && COLOR.a<.998){
            float density=smoothstep(.0,.988,COLOR.b);
            // Blend the bounce across the collarbones under the pendant.
            vec3 fromJaw=point-occluders[1].xyz;
            float low31=1.-smoothstep(.118,.159,-fromJaw.y);
            float chest31=smoothstep(.057,.087,-fromJaw.y)*low31;
            vec3 soft31=throat+vec3(.033,.024,.018)*max(.0,dot(n,left));
            ALBEDO=mix(ALBEDO,soft31,.54*chest31);
            ALBEDO*=1.-vec3(.148,.181,.208)*density;
        }
    }
    ALBEDO=archer_throat(ALBEDO,point,n);
    if(lanka){
        float side=clamp(.36+dot(n,normalize(vec3(-.801,.61,.57))),0.,1.);
        float trim=pow(max(.0,1.-abs(dot(n,v))),2.);
        vec3 hot=vec3(.939,.307,.067)*(.73*trim+.13)*pow(max(.0,dot(n,normalize(vec3(.99,.107,-.51)))),2.);
        float lower=1.-smoothstep(1.419,1.514,point.y);
        float trough=smoothstep(1.126,1.44,point.y)*smoothstep(.14,.297,abs(point.x));
        ALBEDO=ALBEDO*mix(vec3(.619,.596,.741),vec3(1.053,.957,.879),side)*(.67+.313*lower)*(1.-.334*trough)+hot+.062*trim*vec3(.836,.876,1.);
        ALBEDO+=COLOR.g*vec3(.156,.087,.051)*(.64+.73*side);
    }
 ALBEDO*=court_colour;
 if(lotus_plate && COLOR.g>.001){
  float covered=COLOR.g*(1.-COLOR.b);
  ALBEDO*=vec3(1.)-covered*vec3(.55,.63,.69);
 }
 if(barefoot && point.y<.10){
  float foot=1.-smoothstep(.0,.10,point.y);
  float weight=1.-smoothstep(-.002,.019,point.y);
  ALBEDO*=vec3(1.)-weight*vec3(.385,.424,.441)-foot*vec3(.145,.191,.218);
 }
 if(night_arms>.0)ALBEDO*=mix(vec3(1.),vec3(.699,.527,.509),night_arms);
 if(diya_point.y>.47) {
  vec3 incident=diya_point-point;
  float d=length(incident);
  vec3 ray=normalize(mat3(VIEW_MATRIX)*incident);
  float soft=max(0.,.316+.694*dot(ray,n));
  float lampGlow=1./(.049+6.5*d*d);
  ALBEDO+=lamp_strength*vec3(.24,.105,.018)*soft*lampGlow;
 }
}
