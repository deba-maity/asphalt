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
varying flat int layer;
varying vec3 pigment;
varying float haze;
void vertex(){
	vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	projected=project_shadow(w);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-w);
	vec3 sun=normalize(vec3(-.364,.743,.561));
	float key=smoothstep(-.39,.89,dot(n,sun));
	vec3 shade=mix(vec3(.64,.62,.62),vec3(.84,.87,.89),n.y*.5+.5);
	vec3 light=mix(shade,vec3(1.13,1.06,.96),key);
	float slot=COLOR.a*255.;
	layer=int(floor(slot*.05));
	if(mod(slot,20.)>8.){
		float shine=pow(max(0.,dot(n,normalize(sun+eye))),18.);
		light+=vec3(.26,.19,.09)*shine;
	}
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
	ALBEDO=mix(pigment*tile*crossing_light(),mix(vec3(.80,.708,.567),vec3(.385,.359,.403),sunset),haze);
}
