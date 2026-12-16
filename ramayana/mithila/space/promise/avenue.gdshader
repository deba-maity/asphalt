shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
uniform sampler2D courtyard : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D shade : filter_linear_mipmap, repeat_disable;
uniform sampler2D mandala : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool medallion = false;
uniform bool country = false;
uniform bool evening = false;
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
	vec3 fine=texture(road,w.xz*(country?.13:.227)).rgb;
	float path=smoothstep(.17,.87,mask.b+.25*(rough.r-.5));
	vec3 eye=normalize(CAMERA_POSITION_WORLD-w);
	vec3 floor_color;
	if(country){
		vec3 under=texture(courtyard,vec2(.613*w.x+.332*w.z,-.332*w.x+.613*w.z)).rgb;
		float moss=smoothstep(.22,.586,.61*rough.g+.57*under.g-.12);
		vec3 green=mix(vec3(.179,.21,.102),vec3(.429,.459,.196),moss);
		green*=.80+under.g*.477;
		vec3 earth=fine*(.778+.42*under.g);
		path=smoothstep(.01,.96,path+.571*(under.g-.432));
		floor_color=mix(green,earth,path);
	}else{
		floor_color=paving(fine,rough,w.xz,path,eye);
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
	vec3 sun=mix(vec3(1.064,1.03,.988),vec3(.477,.564,.721),mask.r);
	vec3 broad=mix(vec3(1.0),vec3(.61,.58,.58),mask.g);
	float warm=0.0;
	if(evening){
		float nearest=min(abs(mod(w.x+14.,22.)-11.),abs(mod(w.x+8.,22.)-11.));
		vec2 v=vec2(nearest,min(abs(mod(w.z+18.,24.)-12.),abs(w.z-54.)));
		warm=exp(-.39*dot(v,v))*step(abs(w.z),57.);
		sun=sun*vec3(.80,.67,.66)+vec3(1.15,.64,.21)*warm;
	}
	float actors=0.;
	if(use_silhouette && all(greaterThan(shadow_uv,vec2(.004))) && all(lessThan(shadow_uv,vec2(.996)))){
		vec2 d=1./vec2(textureSize(silhouette_map,0));
		actors=.4*texture(silhouette_map,shadow_uv).r;
		actors+=.15*texture(silhouette_map,shadow_uv+d).r;
		actors+=.15*texture(silhouette_map,shadow_uv-d).r;
		actors+=.15*texture(silhouette_map,shadow_uv+d*vec2(-1.,1.)).r;
		actors+=.15*texture(silhouette_map,shadow_uv+d*vec2(1.,-1.)).r;
	}
	vec3 base=floor_color*sun*broad*mix(vec3(1.),vec3(.46,.50,.56),actors);
	ALBEDO=mix(base,vec3(.77,.71,.56),smoothstep(28.,96.,distance(w,CAMERA_POSITION_WORLD))*.52);
}
