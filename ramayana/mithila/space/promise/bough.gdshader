shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://mithila/space/promise/air.gdshaderinc"
uniform sampler2D branches : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float evening=0.;
uniform bool woods=false;
uniform bool potted=false;
uniform bool palace=false;
uniform bool golden=false;
uniform float sightline=0.;
varying vec3 gain;
varying vec3 air;
varying float fade;
varying float detail;
varying flat float tag;

void vertex(){
	vec3 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 eye=CAMERA_POSITION_WORLD-pos;
	float dist=length(eye);
	vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 light_axis=normalize(vec3(-.364,.743,.561));
	float shot=round(COLOR.a*255.);
	if(potted){
		vec2 crop=floor(UV*2.);
		shot=crop.y>0.&&crop.x<1.?21.:22.;
		UV=fract(UV*2.);
		COLOR.gb=vec2(.97-.64*UV.y,.71*pow(1.-UV.y,1.8));
	}
	float species=round(INSTANCE_CUSTOM.r*10.);
	float fig=INSTANCE_CUSTOM.a;
	float seed=INSTANCE_CUSTOM.g;
	float shade=INSTANCE_CUSTOM.b;
	if(potted){seed=.143;shade=.411;}
	bool tree=shot<20.||shot>28.;
	float id=shot;
	float root=1.-UV.y;
	float blossom=0.;
	float night=min(1.,evening*1.256);
	float young=0.;
	if(tree){
		id=fig;
		if(shot==17.&&shade<.246)id=2.;
		if(species>3.){
			if(species==4. || species==5.)id=3.;
			if(shot==18.&&species!=6.){id=species;blossom=1.;}
			if(shot==19.&&species==6.){id=6.;blossom=1.;}
		}
		if(shot==29.)id=29.;
		if(shot>=32.){id=shot-32.;blossom=step(3.5,id);}
		young=step(2.,id)*(1.-step(3.,id));
	}else{
		if(shot==21.){
			if(woods){
				id=seed<.26?10.:(seed<.36?11.:(seed<.45?9.:(seed<.57?8.:14.)));
			}else{
				id=seed<.43?8.:(seed<.667?9.:(seed<.846?11.:10.));
			}
			blossom=id<12.?1.:0.;
		}
		if(shot==22.)id=shade<.513?14.:15.;
		if(shot==23.)id=12.;
		if(shot==24.)id=seed<.19?13.:(shade<.29?14.:12.);
		if(shot==26.)id=seed<.681?3.:1.;
		if(shot==27.){id=seed<.426?5.:(seed<.717?4.:6.);blossom=1.;}
		if(shot==28.){id=6.;blossom=1.;}
	}
	tag=id;
	// The wood, leaf and seed-head respond at different rates to the
	// same travelling gust. Tip weights are authored on each shoot.
	float gust=sin(dot(pos.xz,vec2(.442,.731))+TIME*.903);
	float curl=sin(dot(pos.xz,vec2(1.049,-1.378))+TIME*1.697);
	float wave=gust+.322*curl+.169*sin(pos.y*3.7+TIME*2.08+seed*4.);
	float sway=COLOR.b*(tree?.062:.088);
	VERTEX+=vec3(wave,-.186*wave*wave,.35*wave+.21*curl)*sway;
	// Ray-traced ambient cover from the surrounding crown is separate
	// from incident light on each small group of flowers and leaves.
	float upper=smoothstep(1.35,5.3,pos.y);
	float sunlight=clamp(.326+.636*dot(n,light_axis),0.,1.);
	float side=abs(dot(n,light_axis));
	float scatter=pow(max(0.,dot(-eye/max(.01,dist),light_axis)),5.);
	float sky=COLOR.g;
	if(tree)sky=smoothstep(.025,1.,.618*sky+.262*upper+.117*root+.083*sunlight);
	float key=tree?(.18+.25*sunlight+.53*sky):(.21+.346*side+.39*sky);
	vec3 ambient=mix(vec3(.48,.625,.76),vec3(1.157,1.10,.89),key);
	ambient*=mix(.73,1.13,COLOR.r);
	ambient*=mix(.61,1.077,sky);
	ambient+=vec3(.29,.213,.061)*scatter*(.34+.66*sky);
	ambient+=vec3(.112,.098,.077)*blossom;
	if(!tree)ambient*=woods?vec3(.824,.858,.817):vec3(.95,.973,.96);
	vec3 variation=mix(vec3(.734,.926,.925),vec3(1.07,1.031,.86),shade);
	if(id==2.)variation=mix(variation,vec3(1.),.47);
	ambient*=mix(variation,vec3(1.,.997,.984),blossom*.86);
	if(shot==29.)ambient*=.939;
	ambient*=mix(vec3(1.),vec3(.483,.553,.722),night);
	float haze=woodland_fog(dist,pos.y);
	gain=ambient*(1.-haze);
	air=haze*woodland_light(night,scatter);
	detail=smoothstep(3.,24.,dist);
	fade=tree?smoothstep(.49,1.33,dist):smoothstep(.244,.763,dist);
	UV=(UV+vec2(mod(id,4.),floor(id*.25)))*.25;
}

void fragment(){
	vec4 sample_col=texture(branches,UV);
	if(tag>20.)sample_col=vec4(.31,.226,.143,1.);
	if(golden){
		float value=dot(sample_col.rgb,vec3(.29,.623,.087));
		sample_col.rgb=mix(vec3(.625,.183,.027),vec3(1.341,.87,.231),smoothstep(.146,.548,value));
	}
	vec3 plant=sample_col.rgb*gain;
	if(palace){
		// Roll off the sunlit flowers together. Limiting each colour
		// channel independently bleaches the veins out of ivory petals.
		float peak=max(plant.r,max(plant.g,plant.b));
		float bright=max(.0,peak-.673);
		plant*=1.-(bright-.303*bright/(bright+.303))/max(.02,peak);
	}
	ALBEDO=plant+air;
	// Broad sprays can straddle the chase camera with all four corners
	// metres away. Measure the fragment in view space after wind motion.
	float depth=max(.0,-VERTEX.z);
	float slope=length(VERTEX.xy)/max(.2,depth);
	float centre=1.-smoothstep(.26,.66,slope);
	float reach=mix(.88,2.87,centre);
	float clear_view=smoothstep(.51*reach,reach,depth);
	// Continue the foreground opening through the leaf fans attached to
	// the trunk. The rest of the woodland uses the regular near fade.
	if(sightline>0. && depth<sightline){
		float fraction=depth/sightline;
		float radius=mix(1.2,.23,smoothstep(.24,.97,fraction));
		float edge=smoothstep(radius-.11,radius+.11,slope);
		clear_view=min(clear_view,max(edge,smoothstep(.91,1.,fraction)));
	}
	ALPHA=sample_col.a*min(fade,clear_view);
	ALPHA_SCISSOR_THRESHOLD=.43-.139*detail;
}
