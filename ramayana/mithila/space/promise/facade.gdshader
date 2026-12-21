shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
#include "res://mithila/space/promise/lamplight.gdshaderinc"
#include "res://mithila/space/promise/ford_shadow.gdshaderinc"
uniform sampler2D sandstone : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D plaster : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D lotus : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D timber : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D saffron : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D teal : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D vermilion : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D marble : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D river : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D jali : source_color,filter_linear_mipmap,repeat_disable;
uniform bool under_eaves=false;
uniform sampler2D sky_visibility:filter_linear_mipmap,repeat_disable;
varying flat vec4 face_weights;
varying flat int layer;
varying vec3 pigment;
varying float haze;
varying vec3 grazing;
varying vec2 soleil;
varying float warm_metal;
void vertex(){
	// Four possible orientations on the street grid. Each channel has
	// the same skylight but a separate sun direction behind the eaves.
	vec2 axis=normalize(MODEL_MATRIX[2].zx);
	vec4 directions=max(vec4(.0),vec4(axis,-axis));
	face_weights=directions/max(.001,dot(directions,vec4(1.)));
	vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	projected=project_shadow(w);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-w);
	vec3 sun=normalize(vec3(-.364,.743,.561));
	float key=smoothstep(-.317,.888,dot(n,sun));
	soleil=(VIEW_MATRIX*vec4(sun,0.)).xy;
	grazing=vec3(w.y,smoothstep(13.,32.,distance(CAMERA_POSITION_WORLD,w)),abs(dot(n,eye)));
	vec3 shade=mix(vec3(.352,.408,.533),vec3(.742,.851,.971),n.y*.5+.5);
	vec3 light=mix(shade,vec3(1.166,1.075,.943),key);
	float slot=COLOR.a*255.;
	layer=int(floor(slot*.05));
	warm_metal=.0;
	if(mod(slot,20.)>8.){
		// Alternate bands of reflected sky, stone and dark soil around
		// the rounded lamp stems. Narrow glints follow the camera.
		vec3 direction=reflect(-eye,n);
		float shine=pow(max(0.,dot(n,normalize(sun+eye))),27.);
		float strip=pow(max(.0,1.-abs(direction.y-.146)),6.);
		float cornice=smoothstep(.01,.69,direction.y);
		light*=.56+.491*cornice+.259*key;
		light+=vec3(.427,.343,.258)*strip+vec3(.74,.51,.31)*shine;
		warm_metal=.068*cornice+.255*strip+.773*shine;
	}
	light*=.795+.205*smoothstep(-.06,.671,w.y);
	light+=vec3(.069,.037,.021)*(1.-key)*smoothstep(.08,.9,-n.y);
	if(sunset>.001)light*=lit_at_dusk(w,n,eye,TIME,.0);
	pigment=COLOR.rgb*light;
	haze=smoothstep(25.,92.,distance(CAMERA_POSITION_WORLD,w))*.39;
}
void fragment(){
	vec3 tile=vec3(1.);
	if(layer==1)tile=texture(sandstone,UV).rgb;
	else if(layer==2)tile=texture(plaster,UV).rgb;
	else if(layer==3)tile=texture(lotus,UV).rgb;
	else if(layer==4)tile=texture(timber,UV).rgb;
	else if(layer==5)tile=texture(saffron,UV).rgb;
	else if(layer==6)tile=texture(teal,UV).rgb;
	else if(layer==7)tile=texture(vermilion,UV).rgb;
	else if(layer==8)tile=texture(marble,UV).rgb;
	else if(layer==9)tile=texture(river,UV).rgb;
	else if(layer==10)tile=texture(jali,UV).rgb;
	float value=dot(tile,vec3(.201,.687,.112));
	vec2 slope=vec2(dFdx(value),dFdy(value));
	float contrast=clamp(dot(slope,soleil),-.116,.104);
	// A fine directional relief in the carved bands and the timber.
	float detail=(layer==2||layer==3||layer==4||layer==10)?1.19:.369;
	float footprint=(1.-grazing.y)*smoothstep(.138,.42,grazing.z);
	tile*=1.+contrast*detail*footprint;
	vec3 local=pigment*tile+vec3(.956,.743,.416)*warm_metal*(1.-.54*sunset);
	if(under_eaves){
		float depth=dot(texture(sky_visibility,UV2),face_weights);
		float dusk_light=1.-.42*sunset;
		float influence=mix(.92,.36,grazing.y)*dusk_light;
		vec3 indirect=mix(vec3(.217,.319,.486),vec3(1.168,1.076,1.009),smoothstep(.119,.967,depth));
		local*=mix(vec3(1.),indirect,influence);
	}
	ALBEDO=mix(local*crossing_light(),mix(vec3(.767,.73,.636),vec3(.385,.359,.403),sunset),haze);
}
