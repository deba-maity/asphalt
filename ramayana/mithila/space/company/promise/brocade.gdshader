shader_type spatial;
#ifdef WEDDING_GAUZE
#ifdef DISTANT_GAUZE
render_mode unshaded,cull_disabled;
#else
#ifdef OUTER_GAUZE
render_mode unshaded,cull_back;
#else
render_mode unshaded,cull_front;
#endif
#endif
#else
render_mode unshaded,cull_disabled;
#endif
#include "res://mithila/space/promise/lamplight.gdshaderinc"
#include "res://mithila/space/promise/occluders.gdshaderinc"
#include "res://mithila/space/promise/reflection.gdshaderinc"

uniform sampler2D painting:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D needlework:filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec4 fold_trim=vec4(.0);
uniform vec3 wardrobe=vec3(1.,0.,0.);
uniform int panel=0;
uniform bool ceremony=false;
uniform bool royal_blue=false;
uniform bool procession=false;
uniform bool ascetic=false;
uniform bool shoulder_wrap=false;
uniform vec3 hermit_dye=vec3(1.);
uniform bool river_silk=false;
uniform bool journey_silk=false;
uniform vec3 border_colour=vec3(-1.);
uniform vec3 silk_colour=vec3(.43,.069,.128);
uniform vec3 dye=vec3(1.);
varying vec3 normal_axis;
varying vec3 warp;
varying vec3 weft;
varying vec3 eye_ray;
varying vec3 twilight;
varying float occlusion;
varying float open_sleeve;

void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	eye_ray=CAMERA_POSITION_WORLD-p;
	open_sleeve=smoothstep(.032,.096,-VERTEX.x);
	normal_axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	warp=normalize(MODEL_NORMAL_MATRIX*TANGENT);
	weft=normalize(MODEL_NORMAL_MATRIX*BINORMAL);
	twilight=vec3(1.);
	if (sunset>.001) twilight=lit_at_dusk(p,normal_axis,normalize(eye_ray),TIME,.32);
	vec2 lit=actor_light(p,normal_axis,1.);
	twilight*=sqrt(lit.x)*(.57+.43*lit.y);
	occlusion=dot(COLOR.rgb,wardrobe);
}

// The same UVs are carried by the leg and shoulder pleats. The border
// changes with the wearer, while thread normals and light stay on the silk.
uniform int sari_weave=0;
uniform bool bridal_edge=false;

float zari_line(float distance_to_edge,float width,float aa) {
	return 1.-smoothstep(width-aa,width+aa,distance_to_edge);
}

void woven_panel(vec2 uv, vec3 stitch, inout vec3 silk, inout float metal) {
	bool pallu=uv.y>.64;
	bool plain=sari_weave>=4 && sari_weave<=6;
	float side=abs(uv.y-.826)/.166;
	float crosswise=pallu?1.-side:uv.y/.638;
	float repeat_count=pallu?12.:18.;
	float x=fract(uv.x*repeat_count)-.5;
	float detail=length(fwidth(uv)*vec2(repeat_count,pallu?7.:13.));
	float aa=clamp(detail*.47,.015,.228);
	float fibre=.695+.31*stitch.r+.261*stitch.g;
	vec3 contrast=fold_trim.xyz*fibre;
	vec3 sun=vec3(.964,.724,.353)*fibre;
	float scale=pallu?1.84:6.08;
	float h=crosswise*scale;
	float inside=1.-smoothstep(.87,1.04,h);
	float piping=zari_line(abs(h-.194),.094,aa*.31);
	if(plain) {
		// Cotton checks on a potter's wrap. The nurse has a single muted
		// stripe and the forest costume has two madder-coloured selvedges.
		vec3 base=dye*fibre;
		float ribs=smoothstep(.18,.61,h);
		float warp_line=zari_line(abs(x),.057,aa);
		float weft_line=zari_line(abs(fract(h*2.4)-.5),.05,aa);
		float check=sari_weave==4?max(warp_line,weft_line):.0;
		float bands=zari_line(abs(h-.53),.056,aa*.35);
		if(sari_weave==5)bands=zari_line(abs(h-.45),.17,aa*.35);
		float yarn=max(piping,bands);
		vec3 fabric=base*(.95-.19*check*(1.-smoothstep(.16,.49,detail)));
		fabric=mix(fabric,contrast*.96,yarn);
		float keep=clamp((sari_weave==4?.08:.28)+.20*ribs,.0,.49);
		silk=mix(fabric,silk,keep*(1.-.76*inside));
		silk+=sun*.27*zari_line(abs(h-.342),.019,aa*.26);
		metal*=.16;
	} else if(sari_weave==7) {
		// The piper's striped border echoes the brass windings on the reed.
		float group=abs(fract(3.*h)-.5);
		float narrow=zari_line(group,.16,aa);
		float yarn=inside*mix(narrow,.29,smoothstep(.19,.54,detail));
		silk=mix(silk,contrast,inside*.69);
		silk=mix(silk,sun,yarn*.87);
		metal=mix(metal,yarn,inside);
	} else {
		float top=1.-smoothstep(.42,.72,h);
		// A line of small lotus buds in the cloth. Opposed almond shapes
		// form each pair of petals. The broader shoulder weave uses the
		// same design as the lower border.
		float v=(h-.48)*2.6;
		float bend=abs(x)-.187+v*.185;
		float outer=abs(bend)*3.86+abs(v)*1.18;
		float leaf=zari_line(abs(outer-.48),.097,aa);
		float bud=zari_line(abs(x)*3.+abs(v+.185),.283,aa);
		float flower=max(leaf,bud);
		float arc=.62+.24*(1.-4.*x*x);
		float curve=zari_line(abs(h-arc),.029,aa*.39);
		float pin=zari_line(length(vec2(x,h-arc-.095)),.051,aa*.68);
		float pattern=max(piping,flower);
		if(sari_weave==2)pattern=max(pattern,max(curve,pin));
		if(sari_weave==3) {
			float peak=abs(.84-1.04*abs(x)-h);
			float jewel=zari_line(peak,.046,aa*.58);
			pattern=max(piping,max(jewel,bud));
			top=inside;
		}
		float coverage=smoothstep(.18,.59,detail);
		pattern=mix(pattern,.29,coverage)*inside;
		silk=mix(silk,contrast,top*(sari_weave==2?.27:.73));
		silk=mix(silk,sun,.93*pattern);
		metal=max(metal,pattern);
	}
}

uniform bool janaki_silk=false;
uniform vec3 choli_dye=vec3(.432,.084,.172);
uniform bool spun_cotton=false;
uniform int bridal_silk=0;
float petal(vec2 v,vec2 slope,float radius,float feather){
    float x=dot(v,vec2(-slope.y,slope.x));
    float y=dot(v,slope);
    float d=abs(x)-radius*max(.0,1.-pow(abs(y)*8.0,1.62));
    return (1.-smoothstep(-feather,feather,d))* (1.-smoothstep(.118-feather,.127+feather,abs(y)));
}
float wedding_lotus(vec2 v){
    vec2 uv=v;
    float du=clamp(.45*length(fwidth(v)),.006,.297);
    uv.x+=.5*floor(mod(uv.y,2.));
    uv=fract(uv)-.5;
    uv.x=abs(uv.x);
    // Five filled petals, a spreading pair of leaves and a hanging stem.
    float bud=petal(uv+vec2(.0,.058),vec2(0.,1.),.049,du);
    float outer=petal(uv-vec2(.084,-.02),vec2(.45,-.893),.036,du);
    float side=petal(uv-vec2(.14,.056),vec2(.823,-.566),.032,du);
    float low=petal(uv-vec2(.094,.123),vec2(.997,.077),.026,du);
    float dot1=1.-smoothstep(.031-du,.031+du,length(uv-vec2(.0,.185)));
    float wire=max(max(max(outer,side),max(dot1,bud)),low);
    float knot=1.-smoothstep(.028-du,.028+du,length(uv-vec2(.103,.081)));
    float fill=1.-smoothstep(.026-du,.026+du,length(uv-vec2(.208,-.043)));
    float arched=abs(length((uv-vec2(.134,.164))*vec2(.92,1.14))-.103);
    float fine=1.-smoothstep(.006,.062,du);
    float arc=(1.-smoothstep(.006-du,.011+du,arched))*smoothstep(.127,.171,uv.x);
    wire=max(wire,max(.913*fill,knot)*(.36+.64*fine));
    wire=max(wire,.77*arc*fine);
    return mix(wire,.077,smoothstep(.082,.242,du));
}

// Star blossoms and pairs of mango leaves on Sita's everyday choli.
// The stitch follows the sleeve UV chart as the shoulder rises.
float court_buta(vec2 q) {
    float du=clamp(.44*length(fwidth(q)),.004,.23);
    q.x+=.5*floor(mod(q.y,2.));
    vec2 uv=fract(q)-.5;
    vec2 a=uv-vec2(0.,-.035);
    float radius=length(a);
    float angle=atan(a.y,a.x+.0001);
    float rose=radius-(.126+.041*cos(angle*8.));
    float outline=1.-smoothstep(.009-du,.015+du,abs(rose));
    float bud=1.-smoothstep(.04-du,.043+du,radius);
    float petal_fill=(1.-smoothstep(-du,du,rose))*(.221+.21*cos(angle*8.));
    vec2 m=vec2(abs(uv.x),uv.y);
    float leaf=petal(m-vec2(.098,.158),vec2(.722,-.692),.028,du);
    float drop=1.-smoothstep(.025-du,.026+du,length(m-vec2(0.,.228)));
    float side=1.-smoothstep(.013-du,.022+du,length(m-vec2(.222,.016)));
    float flower=max(max(outline,bud),max(leaf,max(drop,side)));
    return mix(max(.92*flower,petal_fill),.038,smoothstep(.036,.151,du));
}


#ifdef WEDDING_GAUZE
// The first chart collapses to a single sewn point above the forehead.
// Recover the true width of the folded band before tracing its gold cord.
// Across the temples the veil flares from a few millimetres to full width.
vec3 veil_cord(vec2 q){
    float along=q.y*74.2;
    float arc=q.y*108.2;
    float fan=mix(.136,1.,smoothstep(.0,.154,q.y));
    float width=mix(34.2,46.,smoothstep(.18,.356,q.y));
    width=mix(width,31.,smoothstep(.37,.465,q.y));
    float u=min(q.x,1.-q.x)*width*fan;
    float aa=clamp(length(fwidth(vec2(u,along)))*.27,.008,.315);
    float col=1.-smoothstep(.84-aa,.84+aa,u);
    float edge=min(abs(u-.048),abs(u-.821));
    float thread=zari_line(edge,.037,aa*.963);
    float rib=zari_line(min(abs(u-.151),abs(u-.713)),.022,aa);
    float undulate=.433+.185*cos(along*6.283185);
    float branch=zari_line(abs(u-undulate),.041,aa);
    float other=zari_line(abs(.866-u-undulate),.041,aa);
    // Enclosed leaves accented with a turned grain of gold in the eye.
    vec2 tile=vec2(u-.433,fract(along*2.+.5)-.5);
    float eye=zari_line(length(tile*vec2(1.,.6)),.076,aa);
    float raised=max(max(thread,.88*rib),max(.83*max(branch,other),eye));
    float wave=sin(arc*31.416+u*27.);
    float granules=wave*(1.-smoothstep(.042,.147,aa));
    return vec3(raised*col,col,granules);
}
#endif

void fragment(){
	// The bridal cloth narrows as it turns over the hair. Keep the
	// brocade on the same edge, stretching its chart with the cloth.
	vec2 chart=UV;
	if(bridal_edge){
		float fraction=min(UV.x,1.-UV.x);
		float span=1./mix(7.,23.,smoothstep(.012,.34,UV.y));
		float inset=.045*min(1.,fraction/span)+.455*max(.0,(fraction-span)/(.5-span));
		chart.x=UV.x<.5?inset:1.-inset;
	}
	vec3 surface=texture(painting,chart).rgb;
	vec3 stitch=texture(needlework,chart).rgb;
	float foil=smoothstep(.025,.946,stitch.b);
	float gold=foil;
	vec3 ground=surface*dye;
	// The second band of the younger prince's travel silk carries the
	// olive pleats. Thread, relief and folded border follow the same UVs.
	if(panel==0 && UV.y<-.5) {
		vec3 olive=vec3(.29,.322,.157)*clamp(.147+surface.r*1.45,.49,1.21);
		ground=mix(olive*dye,ground,foil);
	}
	if(river_silk) {
		// Alternating warp and weft preserve the undyed metallic print.
		float fibre=.719+.288*stitch.r+.265*stitch.g;
		vec3 silk=dye*fibre*clamp(.44+surface.r*1.15,.53,1.27);
		ground=mix(silk,surface*vec3(1.,1.12,1.26),foil);
		if(journey_silk) {
			// A warm ochre ground, with the small motifs woven in dyed
			// yarn. Reserve the metallic thread for the narrow border.
			ground=mix(silk,vec3(.923,.682,.402)*fibre,.39*foil);
			gold*=.15;
		}
	}
	if(ascetic) {
		// Uneven madder and ochre in a plain hand-woven cloth. The
		// selvage uses undyed yarn on the same loom as the centre field.
		float fibre=clamp(.52+.76*stitch.x+.27*stitch.y,.71,1.27);
		float base=panel==2 ? surface.r : surface.g;
		vec3 bark=panel==0 ? vec3(.638,.291,.103) :
			(panel==1 ? vec3(.229,.057,.026) : vec3(.476,.197,.064));
		ground=hermit_dye*bark*fibre*clamp((panel==2 ? .50+.81*base : .773+1.8*base),.61,1.18);
		ground=mix(ground,vec3(.74,.465,.216)*fibre,foil*.43);
		gold=.0;
	}
	if(ceremony) {
		// Spun pomegranate and ivory with warm metallic edging. Keep the
		// original thread luminance when changing the dye in late scenes.
		if(panel==2) {
			vec3 cream=vec3(.886,.797,.636)*clamp(.205+surface.r*.952,.48,1.16);
			if(royal_blue) cream=vec3(.071,.195,.431)*clamp(.37+surface.r*.92,.7,1.36);
			if(procession) cream=vec3(.036,.364,.353)*clamp(.328+surface.r*.967,.68,1.29);
			if(border_colour.r>=.0)cream=border_colour*clamp(.37+surface.r*.91,.73,1.39);
			ground=mix(cream,surface,.95*foil);
		}else{
			vec3 red=silk_colour*clamp(.137+surface.g*2.75,.44,1.21);
			if(panel==1) red*=vec3(.91,.86,.81);
			ground=mix(red,surface,foil);
		}
	}
	if(sari_weave>0)woven_panel(UV,stitch,ground,gold);
	if(bridal_edge){
		// The front selvages meet at the centre part. The falling silk
		// widens from the crown, so compensate for its changing width.
		float crosswise=min(UV.x,1.-UV.x)*mix(7.,23.,smoothstep(.012,.34,UV.y));
		float distance_along=UV.y*39.;
		float cell=abs(fract(distance_along)-.5);
		float aa=clamp(.57*fwidth(crosswise)+.28*fwidth(distance_along),.014,.63);
		float edge=zari_line(abs(crosswise-.51),.489,aa);
		float lines=zari_line(abs(abs(crosswise-.51)-.407),.046,aa);
		float chain=zari_line(abs(cell+.84*abs(crosswise-.51)-.31),.049,aa);
		float seed=zari_line(length(vec2(crosswise-.51,cell)),.104,aa);
		float detail=max(chain,max(lines,seed));
		float wire=mix(detail,.461,smoothstep(.12,.54,aa));
		float thread=clamp(.71+.327*stitch.r+.25*stitch.g,.65,1.24);
		float arch=abs(crosswise-.52)-(.12+.16*cos(6.28318*distance_along));
		float inset=zari_line(abs(arch),.031,aa);
		float purl=mix(max(wire,.71*inset),.59,smoothstep(.23,.61,aa));
		vec3 edging=mix(vec3(.429,.118,.048),vec3(.986,.723,.336),purl)*thread;
		// Let the lotus and bud weave show through the small chain.
		vec3 silk=surface*vec3(1.024,.89,.946)+vec3(.026,.006,.014);
		vec3 setting=mix(silk,vec3(.878,.509,.153),.36*foil);
		float border=edge*(.18+.67*lines+.085*inset);
		ground=mix(setting,edging,border);
		gold=mix(foil,.19+.81*purl,border);
	}
	// Woven return on the free edge. Both sides of this line are on
	// the same moving panel, so the diamond chain follows every fold.
	if(abs(fold_trim.w)>.1 && UV.y<.64 && (sari_weave<4 || sari_weave>6)){
		float d=sign(fold_trim.w);
		float breadth=abs(fold_trim.w);
		float y=UV.y/.638;
		float turn=.037+.174*pow(max(.0,1.-y),1.57)*(.64+.26*breadth);
		float x=(UV.x-.5)*d-turn;
		float w=.027*breadth;
		float seam=x/w;
		float filter_size=clamp(fwidth(seam)*.61,.009,1.4);
		float strip=1.-smoothstep(1.-filter_size,1.+filter_size,abs(seam));
		float seam_y=(y+.127*x)*18.;
		float space=abs(fract(seam_y)-.5);
		float diamonds=abs(abs(seam)*.684+space-.343);
		float diamonds_aa=1.-smoothstep(.023,.061+filter_size*.44,diamonds);
		float pin=1.-smoothstep(.004,.091+filter_size*.57,length(vec2(seam*.74,space)));
		float line=1.-smoothstep(.023,.055+filter_size*.71,abs(abs(seam)-.824));
		float wire=max(max(diamonds_aa,pin),line);
		float pattern=mix(wire,.32,smoothstep(.17,.93,filter_size));
		float inside=smoothstep(.076,.148,y)*(1.-smoothstep(.876,.941,y));
		vec3 piping=fold_trim.xyz*(.76+.34*stitch.r+.17*stitch.g);
		vec3 edge=mix(piping,vec3(.952,.671,.298),pattern);
		float return_shadow=1.-smoothstep(.0,.45,abs(seam-1.14));
		float tucks=1.-smoothstep(.07,.162,abs(UV.x-.508));
		float narrow=smoothstep(-.28,.86,cos(190.*UV.x+1.25*y))*tucks;
		ground*=1.-(.048*narrow+.22*return_shadow)*inside;
		ground=mix(ground,edge,strip*inside);
		gold=mix(gold,pattern,strip*inside);
	}
    if(janaki_silk && bridal_silk==0 && sari_weave==0) {
        bool sleeve=UV.y< -1.4;
        vec2 loom=UV*(sleeve?vec2(8.2,8.61):vec2(11.6,-10.37));
        float rosette=court_buta(loom);
        float fibre_value=.877+.278*stitch.g+.084*(stitch.r-.5);
        vec3 damask=choli_dye*fibre_value;
        if(spun_cotton)rosette*=.074;
        float rolled=smoothstep(.05,.82,stitch.g);
        vec3 foil_thread=mix(vec3(.672,.323,.136),vec3(1.,.768,.421),rolled);
        vec2 weave=loom*vec2(3.,2.);
        float line=sin(6.2832*weave.x+1.82*cos(weave.y*1.73))*cos(6.2832*weave.y);
        float visible=1.-smoothstep(.19,.733,length(fwidth(weave)));
        damask*=1.+.064*line*visible;
        ground=mix(mix(ground,damask,.883),foil_thread,rosette*.745);
        gold=.702*rosette;
    }
	if(bridal_silk>0) {
        // The scarlet shoulder cloth and madder-red blouse share a muted gold weft.
        float silk_light=clamp(.73+stitch.r*.34+stitch.g*.19,.79,1.21);
        float silk_density=clamp(.81+.31*surface.r,.87,1.066);
        vec3 zari_colour=vec3(.876,.639,.361);
        if(bridal_silk==1) {
            bool arm=UV.y< -1.4;
            float motif=wedding_lotus(UV*(arm?vec2(7.7,8.7):vec2(10.,-9.5)));
            float collar=arm?1.-smoothstep(.028,.043,abs(UV.y+2.385)):0.;
            float braid=abs(fract(28.*UV.x)-.5);
            float chain=1.-smoothstep(.056,.12,abs(braid-.31));
            float stripe=collar*(.33+.58*chain);
            gold=max(.82*motif,stripe);
            ground=mix(vec3(.614,.118,.101)*silk_density,zari_colour,gold)*silk_light;
        }else if(bridal_silk==2){
            float motif=wedding_lotus(UV*vec2(16.,12.));
            float open=smoothstep(.084,.131,UV.y)*(1.-smoothstep(.481,.513,UV.y));
            vec3 yard=mix(vec3(.735,.197,.16)*silk_density,zari_colour,.84*motif);
            ground=mix(ground,yard*silk_light,open);
            gold=mix(gold,.84*motif,open);
            // The free end crossing the blouse is a brighter shade of vermilion.
            float over=smoothstep(.64,.704,UV.y);
            ground=mix(ground,mix(vec3(.79,.195,.126),zari_colour,gold)*silk_light,.42*over);
        }else if(bridal_silk==3) {
            float join=min(UV.x,1.-UV.x)*mix(7.,23.,smoothstep(.012,.34,UV.y));
            float hem=1.-smoothstep(.322,.545,join);
            float petals=wedding_lotus(vec2(UV.x*18.,UV.y*13.));
            float weave=sin(77.*UV.x+6.*cos(UV.y*21.));
            vec3 red=vec3(.66,.112,.084)*silk_density*(.957+.043*weave);
            vec3 border=mix(vec3(.53,.283,.138),vec3(.91,.717,.429),.42+.57*gold);
            ground=mix(mix(red,zari_colour,petals*.66),border,hem)*silk_light;
            gold=mix(.63*petals,.57+.43*gold,hem);
        }
    }
    vec3 v=normalize(eye_ray);
	vec3 geometric=normalize(normal_axis)*(FRONT_FACING?1.:-1.);
	vec2 bump=(stitch.xy-.5)*(panel==2?.73:1.12);
	float valley=.0;
	if(bridal_edge){
		// Long gathers fan out below the pins at the temples. Filter
		// the shallow pleats out before they can shimmer at a distance.
		float hanging=smoothstep(.128,.41,UV.y);
		float phase=UV.x*130.+2.3*sin(11.*UV.y+18.*UV.x);
		float resolved=1.-smoothstep(.31,2.91,fwidth(phase));
		float pleat=sin(phase)+.31*sin(phase*2.-.74);
		bump*=1.22;
		bump.x+=.401*hanging*resolved*pleat;
		bump.y+=.146*hanging*resolved*cos(phase*.91+UV.y*21.);
		valley=.5*hanging*(1.+cos(phase)*resolved);
	}
	vec3 t=normalize(warp);
	vec3 b=normalize(weft);
	vec3 n=normalize(geometric+bump.x*t+bump.y*b);
	vec3 key=normalize(vec3(-.46,.72,.55));
	float light=dot(n,key);
	float direct=smoothstep(-.43,.88,light);
	float sky=n.y*.5+.5;
	float facing=clamp(dot(n,v),.0,1.);
	float rim=pow(1.-facing,3.);
	vec3 diffuse=mix(vec3(.49,.523,.634),vec3(.791,.782,.823),sky);
	diffuse=mix(diffuse,vec3(1.112,1.041,.934),direct);
	diffuse+=vec3(.063,.036,.025)*smoothstep(-.38,.31,n.z);
	// Parallel bundles of fibres light up across the cut of the garment.
	vec3 h=normalize(key+v);
	float nh=clamp(dot(h,n),.0,1.);
	float spindle=dot(h,t);
	float yarn=pow(max(.0,1.-spindle*spindle),25.)*pow(nh,4.);
	float crossgrain=pow(max(.0,1.-pow(abs(dot(h,b)),2.)),42.)*pow(nh,8.);
	vec3 camera_axis=INV_VIEW_MATRIX[0].xyz;
	vec3 card=normalize(.712*cross(camera_axis,vec3(.0,1.,.0))-.693*camera_axis+vec3(.0,.396,.0));
	float soft=smoothstep(-.46,.91,dot(n,card));
	diffuse+=vec3(.193,.156,.121)*soft*(1.-.71*direct);
	float gleam=.132*yarn+.071*crossgrain+.226*rim*(.33+.67*direct);
	vec3 sheen=(vec3(.41,.377,.37)+.83*ground)*gleam;
	float visibility=smoothstep(.01,1.,occlusion);
	vec3 cloth=ground*diffuse+sheen;
	if (gold>.001){
		// No extra fragments or transparent layer for the gold thread.
		vec3 reflected=nearby_light(reflect(-v,n));
		float spark=pow(nh,31.);
		vec3 zari=ground*(.555+.34*direct)+vec3(.31,.184,.076)*dot(reflected,vec3(.32,.57,.11));
		zari+=vec3(.73,.46,.207)*(.30*crossgrain+.29*yarn+.48*spark+.18*rim);
		float band=pow(max(.0,dot(n,normalize(v+card))),19.);
		zari+=vec3(.413,.292,.153)*band;
		cloth=mix(cloth,zari,gold);
	}
	if(bridal_edge){
		// Light through the inner red silk fades below the shoulder.
		// The embroidered border is denser and stays opaque to the flame.
		vec3 reflected=nearby_light(reflect(-v,n));
		float gauze=(1.-gold)*(1.-smoothstep(.28,.89,UV.y));
		float through=dot(reflected,vec3(.41,.46,.13));
		cloth*=1.-.243*valley;
		cloth+=vec3(.179,.041,.038)*gauze*through*(.31+.69*rim);
	}

#ifdef WEDDING_GAUZE
    // A veil transmits more light between the woven motifs and below its crown.
    float inner=min(UV.x,1.-UV.x)*mix(7.,23.,smoothstep(.012,.34,UV.y));
    float band=1.-smoothstep(.426,.64,inner);
    float sheer=smoothstep(.006,.33,UV.y);
    float base_opacity=mix(.727,.438,sheer);
    float selvage=clamp(gold*1.36+band,0.,1.);
    vec3 trim_lace=veil_cord(UV);
    float coverage=mix(base_opacity+.136*rim,.994,max(selvage,trim_lace.y));
#ifdef DISTANT_GAUZE
    if(fract(dot(floor(FRAGCOORD.xy),vec2(.75487767,.56984029)))>coverage){discard;}
#else
    ALPHA=coverage;
#endif
#endif

    if (shoulder_wrap) {
		// The flat metallic yarn bends around the folds. A broad sheen
		// appears along a fold, a fine stripe crosses it in the other
		// direction. Suppress the tight reflection on rough bark cloth.
		float cross_light=dot(n,card);
		vec3 source=normalize(v+card);
		float width=dot(source,b);
		float strand=dot(source,t);
		float plane=clamp(dot(source,n),.0,1.);
		float cloth_lobe=exp2(-8.5*width*width-2.4*strand*strand)*plane;
		float wire=exp2(-74.*strand*strand-8.3*width*width)*plane;
		float light_edge=rim*smoothstep(-.67,.48,cross_light);
		float glancing=cloth_lobe*(.35+.84*stitch.r)+.72*light_edge;
		vec3 filament=mix(vec3(.24,.258,.294),vec3(.397,.258,.213),sunset);
		float surface_lustre=ascetic?.083:(panel==2?(bridal_silk>0?.255:.163):.323);
		cloth+=glancing*surface_lustre*(filament+ground*.395)*(1.-.51*gold);
		vec3 gold_return=vec3(.594,.382,.168)*(.823+.37*stitch.g);
		cloth+=gold*gold_return*(.69*wire+.143*glancing);
		vec3 output_light=twilight*cloth*(.167+.332*visibility+.501*occlusion);
		if(bridal_silk>0){
            vec3 cloth_key=normalize(v+INV_VIEW_MATRIX[1].xyz*.65-INV_VIEW_MATRIX[0].xyz*.51);
            float lit_rim=pow(max(0.,dot(cloth_key,n)),8.);
            float fibre_hot=pow(max(0.,1.-abs(dot(cloth_key,t))),3.)*clamp(dot(cloth_key,n),.0,1.);
            output_light=mix(output_light,ground*(.87+.165*sky),.145);
            output_light+=vec3(.139,.125,.112)*(.23+.77*occlusion)*(.68*lit_rim+.42*fibre_hot);
            output_light+=ground*vec3(.068,.107,.161)*gold;
            float wide_flash=pow(clamp(dot(n,normalize(v+cloth_key)),.0,1.),7.3);
            float faint=clamp(.082+.916*stitch.g,.0,1.);
            vec3 weft_spill=vec3(.204,.114,.062)*faint*gold;
            output_light+=weft_spill*lit_rim;
            if(bridal_silk==1){
                output_light+=vec3(.102,.084,.067)*wide_flash*(.69+.67*faint);
            }else if(bridal_silk==3){
                output_light*=vec3(.962,.954,.961)-vec3(.071,.052,.031)*gold;
            }
        }
        if(janaki_silk){
            // Resolve a single strand of the spun metal warp only across
            // nearby folds, retaining the coarser slub at walking distance.
            vec2 yarn_uv=chart*vec2(247.,189.);
            float thread_step=length(fwidth(yarn_uv));
            float thread_aa=1.-smoothstep(.134,.69,thread_step);
            float cross_aa=1.-smoothstep(.345,1.4,thread_step);
            float strand_phase=6.28318*yarn_uv.x+.441*sin(yarn_uv.y*.865);
            float weft_phase=6.28318*yarn_uv.y+.336*sin(yarn_uv.x*.333);
            float strands=(.52*sin(strand_phase)+.48*sin(weft_phase))*thread_aa;
            float slub=sin(yarn_uv.x*2.11+.72*sin(yarn_uv.y*.61))*cross_aa;
            float lustre=clamp(.827+.159*strands+.138*slub+.21*(stitch.r-.47),.28,1.31);
            vec3 source_ray=normalize(v-.77*camera_axis+INV_VIEW_MATRIX[1].xyz*.683);
            vec3 half_ray=normalize(source_ray+v);
            float shine=pow(max(.0,dot(half_ray,n)),4.);
            float colour_shift=dot(half_ray,b);
            float silken=exp2(-16.*colour_shift*colour_shift)*shine;
            float gold_flash=pow(shine,3.2)*(.4+.6*thread_aa);
            vec3 metallic=vec3(.261,.197,.107)*(.43*glancing+.481*silken+.57*gold_flash);
            vec3 glimmer=vec3(.12,.066,.042)*(.431*silken+.443*shine+.11*rim);
            output_light*=1.+(.043*strands+.042*slub)*(1.+.38*gold);
            output_light+=mix(glimmer,metallic,gold)*lustre*visibility;
            if(bridal_silk==1){
                // Deeper garnet in the underside of the arm. A warm return
                // across the top of each rounded shoulder.
                float sleeve=1.-smoothstep(-1.71,-1.24,UV.y);
                float crescent=smoothstep(.125,.86,sky)*smoothstep(.25,.843,soft);
                vec3 red_velvet=mix(vec3(.889,.774,.836),vec3(1.044,1.027,.962),crescent);
                output_light*=mix(vec3(1.),red_velvet,(1.-gold)*(.72+.28*sleeve));
                output_light+=vec3(.044,.031,.023)*silken*lustre*(1.-gold);
                // Soft vertical reflection on the fitted sleeve.
                float glint=pow(clamp(dot(v,n),.0,1.),4.)*pow(soft,2.);
                float open_arm=pow(max(.0,sky),4.)*sleeve;
                output_light+=vec3(.098,.061,.055)*(.47*glint+.608*open_arm)*lustre;
                output_light*=mix(vec3(1.),vec3(.953,.873,.934),sleeve*(1.-gold)*.73);
                // A broad silk reflection crosses the seam as the arm rises.
                // Keep the gold yarn and the underside of the sleeve separate.
                vec2 cap=(UV-vec2(.236,-2.815))/vec2(.062,.13);
                vec2 gather=(UV-vec2(.192-.76*(UV.y+2.59),-2.59))/vec2(.061,.107);
                float top=exp2(-dot(cap,cap));
                float under=exp2(-dot(gather,gather));
                float yoke=sleeve*open_sleeve*(top+under-top*under);
                float shadow=1.-smoothstep(.106,.341,dot(output_light,vec3(.3,.6,.1)));
                vec3 lifted=ground*vec3(.941,.77,.688)+vec3(.086,.035,.027);
                output_light=mix(output_light,lifted,shadow*yoke*(1.-gold)*.806);
                output_light+=vec3(.166,.069,.046)*yoke*shadow*(.79+.21*lustre);
                output_light+=vec3(.121,.094,.069)*gold*(.45+.55*lustre);
            }else if(bridal_silk==3){
                float rim_wash=pow(1.-facing,1.24)*(.43+.57*sky);
                output_light+=vec3(.171,.053,.021)*rim_wash*(1.-gold);
#ifdef WEDDING_GAUZE
                vec3 brass=vec3(.594,.235,.081)*(.97+.174*stitch.r);
                vec3 beaten=vec3(1.023,.773,.411)*(.82+.21*stitch.g);
                vec3 selvedge=mix(brass,beaten,trim_lace.x);
                vec3 skylight=vec3(.13,.117,.082)*sky;
                vec3 gold_sheen=vec3(.361,.313,.154)*max(glancing,.225+.53*facing);
                vec3 brocade=selvedge*(.788+.231*visibility+.167*trim_lace.z)+skylight;
                brocade+=gold_sheen*(.46+.687*trim_lace.x);
                output_light=mix(output_light,brocade,trim_lace.y*.948);
#endif
            }else if(bridal_silk==0){
                vec3 sage_tint=mix(vec3(.81,.882,.97),vec3(1.071,1.036,.943),soft);
                output_light*=mix(sage_tint,vec3(.985,.943,.968),gold);
            }
        }

        if(janaki_silk){
            float turned=pow(clamp(1.-facing,.0,1.),2.);
            float gilded=smoothstep(.19,.85,gold);
            vec3 silktone=bridal_silk>0 ? vec3(1.036,.867,.967) : vec3(1.046,1.013,1.088);
            vec3 bias=mix(vec3(.0,.009,.028),vec3(.051,.013,.012),smoothstep(.05,.626,output_light.r));
            output_light=mix(output_light*silktone+bias+vec3(.12,.059,.031)*turned,output_light*vec3(1.074,1.053,.996)+vec3(.046,.03,.024)*gilded,gilded);
        }

        vec3 high=max(vec3(.0),output_light-.763);
		ALBEDO=(output_light-high+high/(1.+2.682*high))*(janaki_silk?COLOR.a:1.);
	}else{
		ALBEDO=twilight*cloth*(.24+.30*visibility+.46*occlusion);
	}
}
