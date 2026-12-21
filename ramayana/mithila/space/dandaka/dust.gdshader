shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float drift=.0;
uniform float depth=.281;
uniform vec3 shade=vec3(.501,.341,.193);
uniform vec3 tint=vec3(.93,.767,.49);
varying float rolling;
varying float fade;

float random_value(vec2 p){
	vec3 p3=fract(vec3(p.xyx)*.1031);
	p3+=dot(p3,p3.yzx+33.33);
	return fract((p3.x+p3.y)*p3.z);
}
float grit(vec2 p){
	vec2 i=floor(p),t=fract(p);
	t=t*t*(3.-2.*t);
	return mix(mix(random_value(i),random_value(i+vec2(1.,0.)),t.x),
		mix(random_value(i+vec2(0.,1.)),random_value(i+vec2(1.)),t.x),t.y);
}
void vertex(){
	vec3 at=MODEL_MATRIX[3].xyz;
	rolling=INSTANCE_CUSTOM.w*6.28318;
	float t=rolling+drift*.37;
	at.x+=sin(t)*1.73;
	at.y+=.316*sin(rolling+t*1.271);
	vec3 horizontal=INV_VIEW_MATRIX[0].xyz;
	vec3 vertical=INV_VIEW_MATRIX[1].xyz;
	float radius=INSTANCE_CUSTOM.x;
	vec3 p=at+horizontal*VERTEX.x*radius+vertical*VERTEX.y*radius*INSTANCE_CUSTOM.y;
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.);
	fade=smoothstep(3.4,7.6,distance(at,CAMERA_POSITION_WORLD))*INSTANCE_CUSTOM.z;
}

void fragment(){
	vec2 q=UV*2.-1.;
	vec2 field=q*vec2(3.,1.8)+vec2(rolling-drift*.36,drift*.146);
	float plume=grit(field)*.67+grit(field*2.1)*.33;
	float body=1.-smoothstep(.014,1.037,dot(q,q)+.439*(1.-plume));
	ALBEDO=mix(shade,tint,plume);
	ALPHA=body*depth*fade;
}
