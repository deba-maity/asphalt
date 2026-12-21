shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
uniform sampler2D courtyard : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D litter : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D shade : filter_linear_mipmap, repeat_disable;
uniform sampler2D mandala : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool medallion = false;
#include "res://mithila/space/promise/air.gdshaderinc"
uniform bool country = false;
uniform vec2 banks = vec2(.0);
uniform float dusk = .0;
uniform float stream_height = -.18;
uniform bool evening = false;
uniform int wick_rows[6];
uniform sampler2D silhouette_map : filter_linear, repeat_disable, hint_default_black;
uniform bool use_silhouette = false;
uniform mat4 light_view;
uniform float shadow_width = 10.0;
varying vec3 w;
varying vec2 shadow_uv;
void vertex(){
	w = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	vec3 q=(light_view*vec4(w,1.0)).xyz;
	shadow_uv=vec2(q.x,-q.y)/shadow_width+vec2(0.5);
}
float block_hash(vec2 cell){
	vec3 p=fract(cell.xyx*vec3(.14329,.10871,.11695));
	p+=dot(p,p.yzx+33.13);
	return fract((p.x+p.y)*p.z);
}

// Hand-set slabs. The mortar and bevel use screen-space footprints so
// the thin lines disappear gracefully at grazing angles.
vec3 paving(vec3 clay,vec3 marble,vec2 pos,float path,vec3 eye){
	vec2 q=pos*vec2(1.07,1.704);
	vec2 pixel=max(vec2(.002),fwidth(q));
	q+=(clay.gb-vec2(.51,.337))*.105;
	q.x+=.5*mod(floor(q.y),2.);
	vec2 cell=floor(q);
	float grain=block_hash(cell);
	vec2 radius=fract(q)-.5;
	vec2 edge=.5-abs(radius);
	float joint=min(edge.x*.933,edge.y*.587);
	float aa=clamp(.383*length(pixel),.002,.073);
	float visible=1.-smoothstep(.073,.41,length(pixel));
	float gap=1.-smoothstep(.002,.009+aa,joint);
	float bevel=1.-smoothstep(.012,.032+aa,joint);
	float terracotta=dot(clay,vec3(.19,.694,.116));
	vec3 slab=mix(clay,vec3(terracotta),.255);
	slab=slab*vec3(1.032,1.085,1.176)*(1.04-.113*grain);
	float roll=sign(edge.x<edge.y?radius.x:-radius.y);
	slab*=1.-visible*(.386*gap+.117*bevel*roll);
	slab+=vec3(.016,.018,.021)*visible*bevel*(1.-gap);
	vec2 lane=abs(mod(pos+vec2(11.,12.),vec2(22.,24.))-vec2(11.,12.));
	float curb=min(lane.x,lane.y);
	float edge_distance=abs(curb-2.79);
	float ribbon=1.-smoothstep(.147,.173+aa,edge_distance);
	float rail=1.-smoothstep(.009,.024+aa,abs(edge_distance-.102));
	vec3 jamb=mix(vec3(.441,.204,.122),vec3(.874,.663,.391),rail);
	vec3 floor_color=mix(marble*vec3(.729,.731,.757),slab,path);
	float polish=.042+.082*pow(1.-max(.0,eye.y),3.);
	floor_color+=polish*(.41+terracotta)*vec3(.69,.79,.982);
	return mix(floor_color,jamb*(.58+.617*terracotta),ribbon*.692);
}

void fragment(){
	vec3 mask=texture(shade,w.xz/192.0+vec2(.5)).rgb;
	vec3 rough=texture(courtyard,w.xz*.146).rgb;

	float path=smoothstep(.17,.87,mask.b+.25*(rough.r-.5));
	vec3 eye=normalize(CAMERA_POSITION_WORLD-w);
	vec3 floor_color;
	if(country){
		vec2 bank_uv=vec2(.614*w.x+.334*w.z,-.334*w.x+.614*w.z);
		vec3 under=texture(courtyard,bank_uv).rgb;
		// Carry fine grains through the path and the roots on either side.
		// Alternate the cuts from the long road cloth at both seams.
		float moss=smoothstep(.328,.571,.47*rough.g+.53*under.g);
		vec3 green=mix(vec3(.172,.207,.133),vec3(.463,.52,.219),moss);
		green*=.54+under.g*1.04;
		vec2 cut_uv=w.xz*vec2(.088,.051)+.036*(rough.gb-vec2(.43,.25));
		vec2 wrap=abs(fract(cut_uv*.5)*2.-1.);
		vec3 clay=texture(road,wrap).rgb;
		vec3 earth=mix(clay,under*vec3(1.,1.14,1.19),.37+.21*moss);
		earth*=.68+.722*rough.g;
		float weed=under.g*.68+rough.g*.32;
		path=smoothstep(.09,.936,path+.82*(weed-.434));
		float verge=1.-smoothstep(.05,.44,abs(path-.5));
		floor_color=mix(green,earth,path)*(1.-.127*verge);
		// Pebbles, sticks and leaves in a small, side-lit patch of loam.
		// Vary the amount of debris across the worn path while keeping
		// the direction of cast shadows consistent with the trees.
		vec2 drift=vec2(sin(dot(w.xz,vec2(.321,.712))),cos(dot(w.xz,vec2(1.172,-.297))));
		vec3 debris=texture(litter,(w.xz+.136*drift)/4.413).rgb;
		float drifted=smoothstep(-.72,.33,dot(drift,vec2(.421,.51))+.73*(rough.g-.437));
		float scatter=mix(.437,1.,drifted)*(.62+.24*path+.24*verge);
		vec3 fine=clamp(2.*debris,vec3(.263),vec3(1.89));
		floor_color*=mix(vec3(1.),fine,scatter);
		float to_bank=min(abs(abs(w.z-32.)-8.),min(abs(abs(w.z+7.)-12.),abs(abs(w.z+55.)-7.)));
		bool regional=banks.x<banks.y;
		if(regional)to_bank=min(abs(w.z-banks.x),abs(w.z-banks.y));
		float shore=1.-smoothstep(.16,1.34,to_bank+1.41*(weed-.448));
		float stream=!regional && abs(w.z+7.)<15.?stream_height:-.18;
		float rise=w.y-stream;
		float damp=1.-smoothstep(.018,.147,rise-.34*(under.g-.41));
		float exposed=1.-smoothstep(-.071,.002,w.y);
		vec3 loam=mix(under*vec3(.923,1.104,1.318),clay,.314)*(.516+1.136*rough.g);
		loam*=mix(vec3(1.),fine,.674*scatter)*mix(vec3(1.),vec3(.528,.588,.654),damp);
		float glaze=pow(1.-max(.0,eye.y),3.);
		loam+=vec3(.137,.186,.188)*glaze*damp;
		floor_color=mix(floor_color,loam,max(exposed,shore*(.58+.42*damp)));
		vec2 race=abs(w.xz-vec2(-42.,9.));
		float outer=length(max(vec2(0.),race-vec2(1.791,.886)));
		if(!regional)floor_color*=.663+.337*smoothstep(.0,.572,outer);
	}else{
		floor_color=paving(texture(road,w.xz*.227).rgb,rough,w.xz,path,eye);
	}
	// These markers are set into the paving. Blend the painted stone back
	// into the same ground and let every moving shadow cross the join.
	if(medallion){
		float r=length(UV-vec2(.5));
		float aa=max(.0007,fwidth(r));
		float stripe=1.-smoothstep(.0019,.0046+aa,abs(r-.484));
		vec3 art=texture(mandala,UV).rgb;
		art*=vec3(.978,.921,.89)*(.861+.253*rough.r);
		art=mix(art,vec3(.966,.701,.293),stripe*.91);
		float cut=smoothstep(.482-aa,.496+aa,r);
		floor_color=mix(art,floor_color,cut);
	}
	vec3 sun=mix(vec3(1.051,1.026,.977),vec3(.387,.516,.698),mask.r);
	vec3 broad=mix(vec3(1.0),vec3(.469,.477,.546),mask.g);
	if(!country && abs(w.z)<60. && abs(w.x)<54.) {
		int row=w.z>48.?5:clamp(int(floor((w.z+66.)/24.)),0,4);
		int pair=clamp(int(floor(w.x/22.+.5)),-2,2);
		bool right=w.x>float(pair)*22.;
		int column=2*(pair+2)+(right?1:0);
		vec2 wick=vec2(float(pair)*22.+(right?3.:-3.),row==5?54.:float(row)*24.-54.);
		vec2 v=w.xz-wick;
		float lit=float((wick_rows[row]>>column)&1);
		float r2=dot(v,v);
		float phase=wick.x*1.5+wick.y*4.51;
		float flicker=.979+.041*sin(TIME*10.+phase)+.058*sin(TIME*13.+phase*.34);
		float warm=lit*exp(-.648*r2)*flicker;
		vec2 towards=normalize(CAMERA_POSITION_WORLD.xz-w.xz+vec2(.0001));
		float beam=dot(towards,v);
		float shine=exp(-.99*(r2-.84*beam*beam))*smoothstep(.0,1.11,beam);
		sun*=.57+.43*smoothstep(.02,.287,r2);
		sun+=vec3(1.175,.536,.186)*warm*(evening?1.:.373);
		floor_color+=vec3(.339,.181,.066)*lit*shine*(evening?.94:.31);
	}
	if(evening)sun*=vec3(.807,.676,.702);
	float actors=0.;
	if(use_silhouette && all(greaterThan(shadow_uv,vec2(.004))) && all(lessThan(shadow_uv,vec2(.996)))){
		vec2 d=1./vec2(textureSize(silhouette_map,0));
		actors=.4*texture(silhouette_map,shadow_uv).r;
		actors+=.15*texture(silhouette_map,shadow_uv+d).r;
		actors+=.15*texture(silhouette_map,shadow_uv-d).r;
		actors+=.15*texture(silhouette_map,shadow_uv+d*vec2(-1.,1.)).r;
		actors+=.15*texture(silhouette_map,shadow_uv+d*vec2(1.,-1.)).r;
	}
	vec3 base=floor_color*sun*broad*mix(vec3(1.),vec3(.344,.407,.516),actors);
	vec3 ray=w-CAMERA_POSITION_WORLD;
	float depth=length(ray);
	if(country) {
		// Same air as the tree line, including the damp earth at its
		// base. Distant strips used to pick up a constant ochre haze.
		float late=clamp(dusk*1.256,.0,1.);
		float haze=woodland_fog(depth,w.y)*.875;
		float toward=max(.0,dot(ray,vec3(-.364,.743,.561))/max(.001,depth));
		vec3 tint=woodland_light(late,pow(toward,5.));
		vec3 light=mix(vec3(1.),vec3(.71,.72,.844),late*.778);
		ALBEDO=mix(base*light,tint,haze);
	}else{
		ALBEDO=mix(base,vec3(.77,.71,.56),smoothstep(28.,96.,depth)*.52);
	}
}
