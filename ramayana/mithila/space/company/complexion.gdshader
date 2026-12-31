shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D map:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D relief:hint_normal,filter_linear_mipmap,repeat_disable;
uniform vec3 skin_tint:source_color=vec3(.67,.429,.318);
uniform float tone=1.;
uniform int surface_kind=0;
uniform bool court_fit=false;
uniform bool feminine=false;
uniform bool dusk=false;
uniform bool has_detail=false;
uniform bool vanara=false;
uniform bool maruti=false;
uniform int monster=0;
uniform bool queen=false;
uniform float age=0.;
uniform float identity=0.;
uniform bool portrait=false;
uniform bool whiskers=false;
uniform bool dark_beard=false;
uniform bool court_beard=false;
uniform sampler2D hand_atlas:filter_linear_mipmap_anisotropic,repeat_disable;
uniform bool detailed_hands=false;
uniform bool ridge=false;
uniform float flame_fill=1.;
uniform vec3 lamp_centre=vec3(0.);
uniform vec3 tint_shift=vec3(1.);
uniform bool archer=false;
// Coordinates in the rest frame of the upper chest. Terrain height, a
// moving platform and the giant's stage scale must not change the light.
uniform mat4 to_chest=mat4(1.);
const vec3 NECK=vec3(.0,1.565,-.015);
uniform float height=1.;
uniform vec3 seat=vec3(0.);
uniform bool danger=false;
#include "res://mithila/space/company/market_face.gdshaderinc"
varying vec3 q;
varying vec3 body_point;
void vertex(){
	q=VERTEX;
	if(resident>=.0 && (surface_kind==1 || surface_kind==2)){
		VERTEX=resident_shape(q,false);
		vec3 axis=abs(NORMAL.y)<.9 ? vec3(.0,1.,.0) : vec3(1.,.0,.0);
		vec3 tangent=normalize(cross(axis,NORMAL));
		vec3 du=resident_shape(q+.0005*tangent,false)-VERTEX;
		vec3 dv=resident_shape(q+.0005*cross(NORMAL,tangent),false)-VERTEX;
		vec3 plane=cross(du,dv);
		if(dot(plane,plane)>1.e-16)NORMAL=normalize(plane);
	}
	body_point=(to_chest*MODEL_MATRIX*vec4(VERTEX,1.)).xyz-seat;
}
float sq(float x){return x*x;}
float field(vec2 p,vec2 c,vec2 width){
	vec2 v=(p-c)/width;
	return exp2(-dot(v,v));
}
float safe_pow(float x,float p){return pow(clamp(x,.0,1.),p);}
float grain(vec2 p){
	vec3 v=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
void fragment(){
	vec3 n=normalize(NORMAL);
	vec3 v=normalize(VIEW);
	vec3 side=normalize(vec3(.59,.6,.605));
	vec3 cool=normalize(vec3(-.9,.1,.42));
	vec3 sun=normalize(vec3(-.68,.61,-.69));
	vec3 base=skin_tint;
	vec3 pigment=texture(map,UV).rgb;
	float noise=grain(body_point.xy*6125.+body_point.z*251.);
	float micro=0.;
	float skin=0.;
    float cheekbone=0.;
    float wrinkle=0.;
    float glabella=0.;
	float throat=1.;
	float lip=0.;
	float eyelid=0.;
	float upper=1.;
	float face=0.;
    float nail=0.;
	if(surface_kind==1){
		face=smoothstep(-.029,.017,q.y);
		vec2 point=vec2(abs(q.x),q.y)*1000.;
		float front=smoothstep(.052,.1,q.z);
		base=pigment*vec3(1.015,.987,.985)*tone;
		// Light makeup follows the moving cheek and lip surfaces in local space.
		float cheek=field(point,vec2(43.,66.),vec2(20.,15.))*front;
		lip=field(point,vec2(5.,33.),vec2(22.,7.))*front;
		eyelid=field(point,vec2(33.,92.),vec2(20.,10.))*front;
		float eye_occlusion=field(point,vec2(32.,91.),vec2(29.,13.))*front;
		if(feminine){
            if(!portrait){
                vec2 vtx=vec2(point.x,point.y);
                float groove=field(vtx,vec2(29.,42.),vec2(8.,18.))*front;
                // Ease the baked smile from the neutral albedo. The moving fold is carried by the normals.
                vec3 blurred=textureLod(map,UV,5.1).rgb*tone;
                base=mix(base,blurred,.87*groove);
                base=mix(base,blurred,.16*front*field(vtx,vec2(26.,52.),vec2(17.,8.)));
                float cheek_lum=1.-.16*field(vtx,vec2(41.,70.),vec2(22.,31.))*front;
                base*=cheek_lum;
            }
            vec3 soft=textureLod(map,UV,2.9).rgb*tone;
			float soften=clamp(.33+.34*cheek-.4*eyelid-.24*lip,0.,.64);
			base=mix(base,soft,soften);
			base*=vec3(1.+cheek*.04,1.-cheek*.048,1.-cheek*.006);
			base*=vec3(1.+.09*lip,1.-.188*lip,1.-.094*lip);
			base*=1.-.104*eye_occlusion;
			if(queen){
				base=mix(base,vec3(.656,.369,.249),.06);
				vec2 eye=vec2(point.x-31.,point.y-92.);
				base*=1.-.15*exp(-sq((eye.y+7.-.007*eye.x*eye.x)/2.75)-sq(eye.x/15.))*front;
				base*=1.-.09*exp(-sq((point.x-17.-.46*(53.-point.y))/2.)-sq((point.y-44.)/9.))*front;
			}
		}
		if(archer || vanara){
			float stripe=smoothstep(.107,.112,q.y)*(1.-smoothstep(.139,.144,q.y))*front*smoothstep(.004,.009,abs(q.x));
			base=mix(base,vec3(.737,.466,.317)*tone,stripe*.9*smoothstep(.61,.763,pigment.g));
		}
		// Lashes and brows are a separate material band in the source face UV.
		if(COLOR.r<.13){base=vec3(.09,.045,.037)*(.8+noise*.26);}
		else if(COLOR.r>.91 && COLOR.b<.31){base=vec3(.98,.685,.264);}
		if(whiskers){
            float muzzle=field(point,vec2(23.,33.),vec2(33.,16.));
            float jaw_zone=field(point,vec2(32.,8.),vec2(41.,21.));
            float low=1.-smoothstep(.039,.061,q.y);
            float mask=low*smoothstep(.009,.069,q.z)*smoothstep(.071,.304,max(muzzle,jaw_zone));
            float chroma=(pigment.r-pigment.b)/max(.048,pigment.r);
            float desaturation=1.-smoothstep(.235,.574,chroma);
            float value=.057+.57*pow(age,2.51);
            vec3 dark=vec3(.572,.409,.361)*value;
            float amount=mask*desaturation*(dark_beard?1.:.956);
            base=mix(base,dark*(.84+.29*noise+.513*pigment.r),amount);
        }
        if(court_beard){
            // The beard casts a soft shadow at its roots. Locate it in the
            // head's local coordinates to keep the stubble still on turns.
            float jaw=point.x;
            float root=10.+6.5*exp(-sq(jaw/7.5))+.0104*sq(min(50.,jaw));
            float z=q.z*1000.;
            float whisker=65.-35.*pow(clamp((z-23.)/66.,0.,1.),.64);
            root=mix(root,whisker,smoothstep(43.,58.,jaw));
            float stubble=grain(floor(vec2(z+jaw*.62,point.y)*1.51));
            float line=root-point.y+5.*stubble-2.5;
            float beard=smoothstep(-4.,6.,line)*smoothstep(12.,35.,z)*smoothstep(-19.,1.,point.y);
            float grey=age*age;
            vec3 pigment_hair=vec3(.034,.019,.017)+vec3(.22,.194,.153)*grey;
            base=mix(base,pigment_hair*(.69+.62*stubble),beard*.87);
        }
        if(vanara){
          float muzzle=(1.-smoothstep(.031,.059,abs(q.x)))*(1.-smoothstep(.036,.074,q.y))*smoothstep(.106,.144,q.z);
          float brow=field(point,vec2(33.,94.),vec2(27.,11.));
          float shading=field(point,vec2(51.,27.),vec2(23.,51.))*smoothstep(.05,.094,q.z);
          float temple=field(point,vec2(73.,62.),vec2(16.,48.));
          float light=field(point,vec2(33.,76.),vec2(20.,11.));
          float tip=field(point,vec2(12.,56.),vec2(21.,9.));
          base*=1.-.211*brow-.245*shading-.31*tip-.271*temple+.142*light;
          base*=mix(vec3(1.02,.94,.863),vec3(1.095,.974,.955),muzzle);
          base=mix(base,vec3(.492,.233,.163),.144*muzzle);
          if(feminine){
           // Tara retains the warm muzzle. Ease the carved shadows below
           // the malar plane and light the lower lid into the cheek.
           float cheek_plane=field(point,vec2(39.,49.),vec2(27.,29.))*front;
           float lid_plane=field(point,vec2(33.,89.),vec2(19.,8.))*front;
           base*=1.+.137*brow+.263*shading+.156*tip+.134*temple-.061*light;
           base*=vec3(1.037,1.077,1.086)*(1.+.114*cheek_plane+.052*lid_plane);
          }
          if(maruti){
           vec2 site=point;
           float snout=field(site,vec2(.0,55.),vec2(26.,9.6))*smoothstep(.122,.143,q.z);
           float cheekline=exp2(-sq((site.x-34.-.326*(36.-site.y))/3.73)-sq((site.y-37.)/17.31))*front;
           float jawline=field(site,vec2(16.,14.),vec2(24.,9.3));
           float upperlip=field(site,vec2(11.,22.),vec2(24.,6.24));
           float browline=field(site,vec2(36.,113.),vec2(24.,6.6));
           float gold=field(site,vec2(31.,77.),vec2(21.,11.));
           base=mix(base,vec3(.24,.124,.073)*(.96+.23*noise),.387*snout);
           base*=1.-.218*cheekline-.091*upperlip-.13*browline+.041*jawline+.103*gold;
           float stubble=(grain(floor(site*1.19))-.51)*.059*muzzle;
           base+=vec3(stubble);
           float beard_front=38.1+min(34.,max(-5.,site.y)*.619-.0022*sq(site.y));
           float fibre=grain(floor(vec2(site.x+.33*site.y,site.y*.27)*1.6));
           float fine=grain(floor(vec2(1.31*site.x+.39*site.y,.24*site.y)));
           float sideburn=smoothstep(beard_front-3.,beard_front+13.,site.x+4.73*fibre+1.83*fine)*(1.-smoothstep(58.,100.,site.y));
           sideburn*=smoothstep(-15.,6.,site.y)*smoothstep(.012,.083,q.z);
           base=mix(base,vec3(.132,.068,.05)+vec3(.12,.073,.061)*fine,.822*sideburn);
           lip=max(lip*.362,jawline*.873);
          }
        }
        if(ridge) {
            float dx=point.x-29.;
            float dy=point.y-106.5-.129*dx+.0104*dx*dx;
            float hair=grain(floor(vec2(dx*1.26+dy*.61,dy*.27)));
            float wedge=smoothstep(4.7,9.7,point.x)*(1.-smoothstep(43.,56.,point.x));
            float fil=exp(-sq((dy+.66-1.41*hair)/(3.55+hair)));
            float tuft=exp(-sq((dy+.82)/6.03));
            vec3 ash=vec3(.069,.037,.032)*(.42+hair*.712+age*.23);
            base=mix(base,ash,wedge*front*min(.927,.46*tuft+.54*fil));
        }
        if(monster!=0){
            vec2 mark=point-vec2(32.,93.);
            float outer=exp2(-sq(mark.y/14.)-sq(mark.x/25.));
            float sharp=exp2(-sq((mark.y-.112*mark.x)/7.)-sq(mark.x/23.));
            float mottling=.32*grain(floor(point*1.7))+.31*grain(floor(point*.7))+.37*noise;
            float cheek_mark=0.;
            for(int j=0;j<3;j++){
             float k=float(j);
             float side_stroke=mark.y+12.+k*5.1-.54*mark.x+.007*sq(mark.x)+mottling*1.34;
             cheek_mark+=exp(-sq(side_stroke/1.37)-sq((mark.x-22.)/15.));
            }
            float scar=abs((q.x*1000.-34.)+.145*(point.y-85.)+1.24*sin(point.y*.168)+.72*mottling);
            float seam=(.34*exp(-sq(scar/1.66))-.13*exp(-sq((scar-1.81)/1.79)))*exp(-sq((point.y-97.)/42.))*(1.-sharp);
            float warmth=field(point,vec2(53.,51.),vec2(21.,23.));
            base*=1.-front*(.25*outer+.14*sharp+seam+.147*warmth);
            base*=.923+.185*mottling;
            if(monster==2){
             base*=vec3(.935,.909,.991);
             base*=1.-front*(.34*sharp+.39*outer+.47*cheek_mark+.36*lip);
             base=mix(base,vec3(.041,.019,.022),clamp(cheek_mark*front*.83,0.,1.));
             float stripe=smoothstep(.031,.049,q.y)*(1.-smoothstep(.096,.127,q.y));
             vec2 vtx=point-vec2(32.,90.);
             float drips=exp(-sq((vtx.x-10.+.135*vtx.y-1.18*mottling)/1.1)-sq((vtx.y+8.)/21.));
             drips+=exp(-sq((vtx.x-2.+.174*vtx.y+.97*mottling)/.73)-sq((vtx.y+8.)/16.));
             base*=1.-clamp(drips*.69*stripe*front,0.,.85);
            }
        }
        base*=tint_shift;
        // Soft folds follow the face, including the moving outer corners and the cheek pads.
        float life=age*(.57+.43*age)*front;
        vec2 xy=point;
        float contour=abs(xy.x-19.+.392*(xy.y-52.)+.006*sq(xy.y-42.));
        float furrow=exp2(-sq(contour/1.64)-sq((xy.y-41.)/15.));
        float bag=field(vec2(xy.x,xy.y-.012*sq(xy.x-31.)),vec2(31.,82.),vec2(15.,1.61));
        float orbit=field(xy,vec2(35.,83.),vec2(21.,7.4));
        float lines=0.;
        for(int i=-1;i<=1;i++){
         float k=float(i);
         lines+=field(vec2(xy.x,xy.y-(xy.x-45.)*(.29*k-.071)+.57*sin(.33*xy.x)),vec2(53.,92.+2.63*k),vec2(7.4,.65));
         lines+=field(vec2(xy.x,xy.y+.0031*sq(xy.x)+.54*cos(.33*xy.x)),vec2(21.,133.+5.4*k),vec2(22.,.84))*.7;
        }
        vec3 warm=vec3(.219,.163,.129);
        float aged=dot(base,vec3(.36,.52,.12));
        base=mix(base,vec3(aged)*vec3(1.10,1.,.918),life*.31);
        base*=1.-life*(.32*furrow+.17*bag+.16*orbit+.226*lines);
        base*=1.-life*.121*field(xy,vec2(45.,41.),vec2(19.,14.));
        base*=1.-.069*front*field(xy,vec2(54.,102.),vec2(18.,42.));
        if(feminine){
         float blush=field(xy,vec2(47.,63.),vec2(20.,13.))*front;
         base*=mix(vec3(1.),vec3(.97,1.01,1.021),blush);
         if(portrait){
          float bow=field(xy,vec2(11.,34.),vec2(19.,7.))*front;
          base=mix(base,base*vec3(.78+.16*identity,.91+.09*identity,1.),bow);
          base*=vec3(.98+.04*identity,.997,1.);
             vec2 eye=vec2(xy.x-30.,xy.y-94.);
             float browbone=field(eye,vec2(2.,16.),vec2(22.,9.))*front;
             float shadow=field(eye,vec2(0.,6.),vec2(19.,9.))*front;
             base*=1.-.092*browbone-.21*shadow;
             float lid=exp2(-sq((eye.y-7.+.012*sq(eye.x))/2.2)-sq(eye.x/14.9))*front;
             base*=vec3(1.-.21*lid,1.-.24*lid,1.-.19*lid);
             float eye_bag=field(eye,vec2(3.,-8.),vec2(19.,3.))*front;
             base*=1.+.056*eye_bag;
             float rouge=field(xy,vec2(44.,65.),vec2(25.,17.))*front;
             float blush_value=grain(floor(q.xy*455.));
             base*=vec3(1.-.025*rouge,1.+.081*rouge,1.+.039*rouge);
             float nose_light=field(xy,vec2(1.,66.),vec2(6.4,25.))*front;
             float nose_side=field(xy,vec2(12.,76.),vec2(7.,22.))*front;
             base*=1.+.113*nose_light-.111*nose_side;
             float cheek_lift=field(xy,vec2(41.,66.),vec2(27.,11.))*front;
             float cheek_low=field(xy,vec2(44.,46.),vec2(15.,13.))*front;
             base*=1.+.081*cheek_lift-.144*cheek_low;
             base*=1.-.16*field(xy,vec2(10.,25.),vec2(18.,4.))*front;
             base*=mix(1.,.911+.054*blush_value,rouge*.65);
             base*=1.-.124*field(xy,vec2(34.,123.),vec2(32.,22.))*front;
             cheekbone=cheek_lift;
             glabella=nose_light;
         }
        }
        base=mix(skin_tint,base,face);
		if(has_detail){
			vec2 pores=texture(relief,UV).rg*2.-1.;
			n=normalize(n+(vec3(pores.rg,0.))*(feminine?.098:.17)*face);
		}
		throat=.75+.25*smoothstep(-.035,.012,q.y);
		upper=1.-.181*smoothstep(.124,.146,q.y);
	}else if(surface_kind==0 || surface_kind==3){
		float rel=body_point.y/height;
		float centre=exp(-sq(body_point.x/(.089*height)));
		float chin=smoothstep(1.517,1.614,rel);
		throat=1.-.31*chin*centre;
		float bones=exp(-sq((rel-1.498-abs(body_point.x)*.094)/.017))*smoothstep(.012,.074,abs(body_point.x));
		if(surface_kind==0){
			vec3 melanin=feminine?vec3(.713,.596,.541):vec3(.67,.437,.308);
			vec3 texel=base*clamp(pigment/melanin,vec3(.77),vec3(1.19));
			float collar=smoothstep(1.48,1.572,rel)*centre;
			base=mix(base,texel,(1.-collar)*.74);
            if(vanara){
             vec3 tint=detailed_hands?vec3(COLOR.a,1.0134*COLOR.b,COLOR.b):COLOR.rgb;
             base*=mix(vec3(1.),clamp(tint,vec3(.427),vec3(1.24)),.642);
             base*=vec3(1.076,.962,.914);
            }
			if(has_detail){
				vec2 bump=texture(relief,UV).rg*2.-1.;
				n=normalize(n+(vec3(bump.rg,0.))*.095);
			}
            if(detailed_hands){
                vec2 du=dFdx(UV2);
                vec2 dv=dFdy(UV2);
                vec3 dx=dFdx(VERTEX);
                vec3 dy=dFdy(VERTEX);
                if(COLOR.g>.003){
                    // Recover the surface gradient from the moving hand.
                    // The UV is continuous across the finger joints.
                    vec4 outside=textureGrad(hand_atlas,UV2,du,dv);
                    vec4 inside=textureGrad(hand_atlas,UV2+vec2(0.,.5),du,dv);
                    float palm=1.-smoothstep(.36,.64,COLOR.r);
                    vec4 relief_map=mix(outside,inside,palm);
                    float amount=COLOR.g*smoothstep(.011,.25,dot(v,n));
                    vec3 along=cross(dy,n);
                    vec3 across=cross(n,dx);
                    float det=dot(dx,along);
                    vec2 gradient=(relief_map.rg-.5)*vec2(.108,.119);
                    vec3 change=(dot(gradient,du)*along+dot(gradient,dv)*across)*sign(det)/max(1.e-10,abs(det));
                    n=normalize(n+amount*change*.82);
                    float depth=(relief_map.b-.5)*amount;
                    nail=amount*smoothstep(.125,.975,relief_map.a);
                    base*=1.+depth*mix(.773,.531,palm);
                    base+=vec3(.061,.036,.024)*palm*amount;
                    base+=vec3(.113,.079,.069)*nail;
                }
            }
		}
		base*=1.-.077*bones;
		base*=1.-.099*exp(-sq((rel-1.545)/.022))*centre;
	}
	float body_y=body_point.y/max(.4,height);
	float band=1.-smoothstep(1.53,1.637,body_y);
	float radial=length(vec2(body_point.x,body_point.z-.005));
	float neck=smoothstep(1.495,1.596,body_y)*(1.-smoothstep(1.63,1.669,body_y))*(1.-smoothstep(.074,.122,radial));
	float fall=exp(-sq((body_y-1.588)/.066)-sq(body_point.x/.094));
	if(surface_kind==3 || surface_kind==0 || (surface_kind==1 && q.y<.0 && q.z<.071)){
		// Shared cylindrical normal and light falloff across the deforming neck seam.
		vec3 radial_n=normalize(mat3(VIEW_MATRIX)*(vec3(body_point.x,.009,body_point.z-.018)*mat3(to_chest)));
		n=normalize(mix(n,radial_n,neck*.76));
		throat=mix(throat,1.-.28*fall,min(1.,.37+neck));
		base*=1.-.046*fall;
	}
	float key=dot(n,side);
	if(surface_kind==3 || surface_kind==0){
		float mask=surface_kind==3?1.:smoothstep(1.505,1.563,body_y);
		float form=clamp(.53+.6*body_point.x/.065,-.44,1.);
		key=mix(key,form,mask*.68);
	}
	float soft=dot(n,cool);
	float edge=dot(n,sun);
	vec3 scatter=clamp((vec3(key)+vec3(.44,.325,.293))/vec3(1.44,1.325,1.293),0.,1.);
	vec3 lift=dusk?vec3(.213,.19,.257):vec3(.305,.31,.375);
	vec3 key_tint=dusk?vec3(1.042,.852,.68):vec3(.91,.85,.77);
	vec3 wrap=vec3(.146,.182,.21)*smoothstep(-.18,1.,soft);
	vec3 irradiance=lift+key_tint*scatter+wrap;
	float shine=safe_pow(dot(n,normalize(side+v)),52.)*.046+safe_pow(dot(n,normalize(side+v)),13.)*.047;
	shine*=1.+lip*.9;
    shine+=nail*(.017+.166*safe_pow(dot(n,normalize(side+v)),83.));
    shine*=1.+cheekbone*.44+glabella*.72;
    shine*=1.-age*.35;
	float rim=safe_pow(1.-dot(n,v),2.65);
	float hot=smoothstep(.02,.92,edge)*(.11+.47*rim);
	vec3 coloured_rim=dusk?vec3(1.,.33,.119):vec3(1.,.743,.486);
	vec3 c=base*irradiance*upper*throat+vec3(1.,.895,.779)*shine*throat+coloured_rim*hot;
	if(surface_kind==0 || surface_kind==3){
		float occlusion=smoothstep(1.625,1.664,body_y);
		c*=1.-.205*occlusion;
	}
	c+=vec3(.051,.065,.096)*rim*(.63+.29*soft);
	// Derive a common neck coordinate from the animated joint. No painted seam between meshes.
	vec3 joint=body_point/height-NECK;
	if(surface_kind==0 || surface_kind==3 || (surface_kind==1 && q.y<.024 && q.z<.091)){
		float width=(vanara?.073:(feminine?.050:.061));
		float ext=length(vec2(joint.x,joint.z-.009));
		float cover=(1.-smoothstep(.98,1.4,ext/width))*smoothstep(-.046,.012,joint.y);
		if(surface_kind==3)cover=1.;
		if(court_fit && surface_kind==0){
			// Share the nape's falloff all the way across the open collar edge.
			float collar=smoothstep(-.046,-.009,joint.y)*(1.-smoothstep(.069,.102,ext));
			cover=max(cover,collar);
		}
		if(surface_kind==1){
           cover=(1.-smoothstep(.053,.091,q.z))*(1.-smoothstep(-.006,.024,q.y));
        }
        if(surface_kind==0)cover=max(cover,smoothstep(.001,.026,joint.y)*(1.-smoothstep(.062,.093,ext)));
		vec3 norm_world=normalize(vec3(joint.x,.006,joint.z-.010));
		vec3 normal=normalize(mat3(VIEW_MATRIX)*(norm_world*mat3(to_chest)));
		vec3 a=normalize(vec3(.74,.42,.59));
		float side_light=smoothstep(-.54,1.,dot(normal,a));
		vec3 lit=skin_tint*mix(vec3(.523,.563,.671),vec3(1.115,1.044,.986),side_light);
		float h=joint.y;
		float centre=1.-smoothstep(.026,.068,abs(joint.x));
		float jaw=exp(-sq((h-.065)/.037))*(.51+.48*centre);
		float fold=exp(-sq((abs(joint.x)-.032-.35*(h-.045))/.008));
		lit*=1.-.329*jaw-.067*fold;
		lit+=vec3(.069,.041,.029)*smoothstep(.7,1.,normal.x);
		lit+=vec3(.149,.077,.028)*pow(1.-clamp(dot(normal,v),.0,1.),3.);
		lit*=1.-.075*exp(-sq((h-.016)/.006));
		c=mix(c,lit,cover);
	}
	if(vanara){
      vec3 halfvec=normalize(side+v);
      float lustre=safe_pow(dot(n,halfvec),31.)*.097+safe_pow(dot(n,halfvec),126.)*.071;
      float burnish=.44+.56*max(.0,key);
      float edge_light=safe_pow(dot(n,normalize(vec3(-.88,.56,-.38))),2.84);
      float occlusion=1.-smoothstep(.16,.62,dot(c,vec3(.38,.53,.09)));
      float skinfill=.25+.73*burnish;
      c*=mix(vec3(.738,.716,.812),vec3(1.019,1.005,.99),skinfill-.39*occlusion);
      c+=vec3(.94,.74,.58)*lustre*(.49+.51*burnish)*(1.-occlusion*.74);
      c+=vec3(.99,.545,.16)*edge_light*(.146+.586*rim);
      c+=vec3(.164,.207,.282)*rim*safe_pow(soft,3.1);
      c+=vec3(.99,.685,.426)*safe_pow(edge,1.64)*.25;
      float pore=grain(floor(UV*3309.+1.55*grain(floor(UV*413.))));
      c+=(pore-.5)*.022*(1.-smoothstep(.037,.071,fwidth(UV.x)));
    }
    c+=(noise-.5)*.013;
	if(surface_kind==2){
		vec2 pupil=(UV-vec2(.50,.50))*(portrait?5.58:5.9);
		if(portrait)pupil.y-=.066;
        if(feminine && vanara)pupil=pupil*vec2(.877,.878)-vec2(.027,.045);
  if(maruti)pupil.y-=.021;
		float r=length(pupil);
		float aa=min(.175,max(.004,fwidth(r)));
		float upper_shadow=smoothstep(-.80,.35,pupil.y);
		float sclera=smoothstep(.91-aa,1.+aa,r);
		float angle=atan(pupil.y,pupil.x);
		float lines=.018*sin(angle*29.+r*6.2)+.021*sin(angle*47.-8.*r);
		float bed=smoothstep(.32,.64,r)*(1.-smoothstep(.77,1.01,r));
		vec3 hues=danger?vec3(.51,.245,.069):mix(vec3(.24,.109,.058),vec3(.368,.23,.112),identity);
		if(vanara)hues=mix(vec3(.521,.266,.067),hues,.29);
        if(feminine && vanara)hues=vec3(.311,.136,.053);
        vec3 result=vec3(.064,.031,.023)+hues*bed*(.27+.67*upper_shadow)+vec3(.92,.823,.51)*lines*bed;
		result*=.76+.24*upper_shadow;
		vec3 white=vec3(.81,.714,.643)*(.39+.49*upper_shadow)*(.82+.18*max(.0,key))*(1.-.28*smoothstep(.9,2.1,abs(pupil.x)));
		if(monster!=0){
          result+=bed*vec3(1.,.271,.026)*(.587+.352*upper_shadow);
          if(monster==2)white*=vec3(.37,.28,.24);
        }
        c=mix(result,white,sclera);
		vec2 window=pupil-vec2(.261,-.276);
		float sky=field(pupil,vec2(.0,-.56),vec2(.81,.48));
		float gleam=1.-smoothstep(.067-aa*.43,.138+aa*.54,length(window*vec2(.872,1.39)));
		float small=1.-smoothstep(.004,.063+aa*.34,length(window-vec2(-.26,.056)));
  if(feminine && vanara){
   vec2 star=pupil-vec2(.291,-.162);
   gleam=1.-smoothstep(.078-aa*.44,.141+aa*.54,length(star*vec2(.925,1.126)));
   small=1.-smoothstep(.011,.083+aa*.38,length(star+vec2(.268,.018)));
   c*=vec3(.906,.836,.852);
   c+=vec3(.176,.089,.039)*field(pupil,vec2(.04,.564),vec2(.533,.181))*bed;
  }
  if(maruti){
   vec2 flare=pupil-vec2(.326,-.123);
   gleam=(1.-smoothstep(.074-aa*.38,.124+aa*.47,length(flare*vec2(.91,1.12))))*.964;
   small=1.-smoothstep(.004,.072+aa*.43,length(flare+vec2(.246,.01)));
   c*=vec3(.889,.821,.857);
   c+=vec3(.071,.085,.094)*field(pupil,vec2(.071,-.062),vec2(.704,.267));
   c+=vec3(.143,.074,.036)*field(pupil,vec2(.013,.542),vec2(.536,.167))*bed;
  }
		c+=vec3(.071,.089,.12)*sky*(1.-sclera)+vec3(.944,.916,.873)*(gleam*.76+small*.54);
		c+=vec3(.108,.073,.042)*field(pupil,vec2(-.14,.668),vec2(.39,.118));
	}
    if(lamp_centre.y>.47){
     vec3 light=lamp_centre-(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
     float cosine=dot(n,normalize(mat3(VIEW_MATRIX)*light));
     c+=flame_fill*vec3(.231,.104,.028)*max(.0,.24+.76*cosine)/(.078+6.29*dot(light,light));
    }
	if(court_fit && surface_kind==0){
		float weight=clamp(-UV2.y,.0,1.);
		c*=1.-.69*weight*(1.-UV2.x);
	}
	if(feminine && vanara && surface_kind==1){
		// Diffuse the hard vertical highlight down the nose bridge and
		// keep the eyelid fold and lip corners in the shade of the face.
		vec2 p=vec2(abs(q.x),q.y)*1000.;
		float front=smoothstep(.07,.104,q.z);
		float bridge=field(p,vec2(1.,77.),vec2(6.,22.));
		float lid=field(p,vec2(33.,84.),vec2(22.,7.));
		float cheek=field(p,vec2(45.,65.),vec2(18.,16.));
		float crease=field(p,vec2(23.,32.),vec2(7.,4.));
		float strength=smoothstep(.174,.489,dot(c,vec3(.46,.44,.1)));
		c*=1.-front*strength*(.236*bridge+.16*lid+.31*crease);
		c+=front*cheek*vec3(.038,.007,.007);
		c+=vec3(.052,.027,.023)*field(p,vec2(44.,36.),vec2(17.,21.))*front;
	}
	if(feminine && vanara && (surface_kind==0 || surface_kind==3 || surface_kind==1)){
		// Retain a gradual contact shadow as the jaw tips over the throat.
		float width=length(vec2(joint.x,joint.z-.01));
		float centre=1.-smoothstep(.055,.103,width);
		if(surface_kind==1)centre*=(1.-smoothstep(.005,.039,q.y))*(1.-smoothstep(.046,.082,q.z));
		float jaw=exp2(-sq((joint.y-.044)/.029))*centre;
		float rise=exp2(-sq((joint.y+.011)/.041))*centre;
		c*=1.-.168*jaw;
		c=mix(c,min(c,vec3(.572,.327,.229)),.64*rise);
	}
	if(maruti && surface_kind==1){
		// Occlude the grazing rim on the underside of the eyelid and lashes.
		float x=abs(q.x)*1000.;
		float y=q.y*1000.-101.1+.022*sq(x-36.);
		float lid=smoothstep(.096,.105,q.z)*smoothstep(16.,23.,x)*(1.-smoothstep(46.,55.,x));
		float m=lid*exp2(-sq(y/3.8))*smoothstep(.128,.363,dot(c,vec3(.40,.49,.11)));
		c=mix(c,min(c,vec3(.179,.095,.067)),m);
	}
	if(resident>=.0){
		if(surface_kind==1)c=resident_pigment(c,q,false);
		if(surface_kind==2)c=mix(c,c*vec3(.71,.73,.77),1.-smoothstep(.4,.75,c.r));
		if(surface_kind==0){
			// The skin map carries the hands and broad anatomy. Shape the
			// collar under the shoulder cloth in the moving chest frame.
			vec2 chest=vec2(abs(body_point.x),body_point.y);
			float collar=chest.y-.176*chest.x;
			float front=smoothstep(.006,.097,body_point.z)*(1.-smoothstep(.157,.223,chest.x));
			float hollow=field(vec2(chest.x,collar),vec2(.087,1.462),vec2(.075,.021));
			float clavicle=field(vec2(chest.x,collar),vec2(.075,1.483),vec2(.093,.012));
			float breast=field(chest,vec2(.096,1.379),vec2(.097,.061));
			float fold=field(chest,vec2(.11,1.284),vec2(.067,.031));
			c*=1.+front*(.097*clavicle-.169*hollow+.037*breast-.122*fold);
			c*=1.-.115*age*smoothstep(.58,1.27,chest.y);
		}
	}
	ALBEDO=max(c,vec3(0.));
}
