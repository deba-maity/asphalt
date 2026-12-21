shader_type spatial;
render_mode unshaded,cull_disabled;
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

void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	eye_ray=CAMERA_POSITION_WORLD-p;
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
		float surface_lustre=ascetic?.083:(panel==2?.163:.323);
		cloth+=glancing*surface_lustre*(filament+ground*.395)*(1.-.51*gold);
		vec3 gold_return=vec3(.594,.382,.168)*(.823+.37*stitch.g);
		cloth+=gold*gold_return*(.69*wire+.143*glancing);
		vec3 output_light=twilight*cloth*(.167+.332*visibility+.501*occlusion);
		vec3 high=max(vec3(.0),output_light-.763);
		ALBEDO=output_light-high+high/(1.+2.682*high);
	}else{
		ALBEDO=twilight*cloth*(.24+.30*visibility+.46*occlusion);
	}
}
