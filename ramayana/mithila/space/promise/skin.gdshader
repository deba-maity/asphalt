shader_type spatial;
render_mode unshaded, cull_back;
#include "res://mithila/space/promise/dermis.gdshaderinc"

uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D contact : filter_linear_mipmap, repeat_disable;
uniform sampler2D hands : filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool paint_hands=false;
uniform bool shade_throat=false;
uniform float rose=0.;
uniform vec3 complexion=vec3(1.);
uniform float relief_strength=0.;
uniform mat4 companion;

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
	if(companion[0].w>.0 && COLOR.b>.01){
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
float bridal_lotus(vec2 uv, float palm, float pixel){
	vec2 q=uv*vec2(192.,230.4)-vec2(62.,44.);
	float radius=length(q);
	float theta=atan(q.y,q.x+.00001);
	float lobe=.5+.5*cos(theta*8.);
	float petal=11.8+7.2*lobe;
	float aa=clamp(.69*pixel,.38,3.9);
	float ring=abs(radius-7.76)-.94;
	float outline=abs(radius-petal)-.96;
	float bud=radius-4.5;
	float spot=length(vec2(radius-23.8,7.4*sin(theta*8.)))-1.56;
	float stem=abs(q.y+3.8*sin(q.x*.137))-.8;
	float chain=max(stem,max(q.x+18.,-q.x-36.));
	float link=abs(q.x+37.+1.9*sin(q.y*.43))-1.14;
	float motif=min(min(min(bud,ring),min(outline,spot)),min(chain,link));
	float flower=1.-smoothstep(-aa,aa,motif);
	float fine=1.-smoothstep(1.16,5.35,pixel);
	float stamp=1.-smoothstep(5.-aa,8.+aa,radius);
	float ink=mix(stamp,flower,fine);
	// Position the bands separately on the finger joints and taper
	// the colour of the fingertips before the edge of the nail.
	float along=q.x+smoothstep(17.,34.,-q.y)*14.;
	float finger=1.-smoothstep(32.,43.,abs(q.y+2.7));
	float stripe=min(abs(along-54.)-1.4,abs(along-60.4)-.8);
	float band=1.-smoothstep(-aa,aa,stripe);
	float tips=smoothstep(84.,91.,along);
	return clamp(ink*(.67+.24*palm)+finger*(fine*.73*band+.67*tips),.0,1.);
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
	if(paint_hands)slope*=1.-neck*neck;
	vec3 normal = normalize(plane+tangent_axis*slope.x+bi_axis*slope.y);
	float occlusion=dot(wardrobe,texture(contact,UV).rgb);
	// The shoulder and neck can use the second chart outside the
	// hands. Scatter some fill light into the upper edge of the arm
	// crease. Keep the contact underneath the arm and collar intact.
	if (relief_strength>.0) {
		float mask=1.-step(.003,COLOR.g);
		float fill=mask*max(.75*UV2.x,.31*UV2.y);
		occlusion+=max(.0,.75-occlusion)*fill;
	}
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
	rgb*=1.+.211*dot(normal-plane,DAY_KEY)+.082*detail.z;
	float oil=.334+.15*detail.z+.216*relief_mix;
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
			vec2 gradient=(relief_map.rg-.5)*vec2(.192,.2304);
			vec3 perturb=dot(gradient,du)*along+dot(gradient,dv)*across;
			perturb*=inverse_area;
			normal=normalize(normal+perturb*blend*.89);
			float emphasis=(relief_map.b-.5)*blend;
			rgb*=1.+emphasis*mix(.76,.58,inside);
			rgb+=vec3(.051,.032,.043)*inside*blend;
			rgb+=vec3(.083,.067,.079)*nail;
			rgb+=vec3(.136,.206,.225)*max(emphasis,0.)*nail;
			oil+=nail*1.38;
			if(rose>.0) {
				float tip=smoothstep(.595,.903,UV2.x);
				float warm=blend*rose*mix(.23,1.,max(tip,.67*inside));
				rgb*=vec3(1.,1.-.163*warm,1.-.109*warm);
				rgb+=vec3(.073,.019,.035)*warm;
				oil+=.67*rose*nail;
				if(rose>.90){
					float pixel=max(length(du*vec2(192.,230.4)),length(dv*vec2(192.,230.4)));
					float stain=bridal_lotus(UV2,inside,pixel)*blend*(1.-nail);
					rgb=mix(rgb,rgb*vec3(.541,.185,.166),stain);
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
}
