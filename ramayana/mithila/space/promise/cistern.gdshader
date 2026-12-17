shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D hills : source_color, filter_linear_mipmap, repeat_enable;
uniform float dusk = 0.;
varying vec3 local;
varying vec3 point;
varying vec3 normal_world;

void vertex(){
	local=VERTEX;
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec3 eye=normalize(CAMERA_POSITION_WORLD-point);
	vec2 p=local.xz;
	float r=length(p);
	float wave=sin(dot(p,vec2(2.617,-3.982))+1.244*TIME+.742*sin(p.y));
	float fall=sin(r*14.1-TIME*3.11+.571*wave);
	float bounce=cos(dot(p,vec2(-2.179,-6.379))+wave*1.174-TIME*.861);
	vec3 n=normalize(vec3(.021*wave+.033*fall,1.,.02*bounce+.016*fall));
	vec3 reflected=reflect(-eye,n);
	vec2 uv=vec2(atan(reflected.x,reflected.z)/6.283185+.5,clamp((.226-reflected.y)/.399,.044,.816));
	vec3 sky=texture(hills,uv,1.57).rgb;
	sky=mix(sky,vec3(.322,.309,.456),dusk);
	float rim=1.-clamp(dot(eye,n),.0,1.);
	// A glimpse of the submerged tile pattern at a steep viewing angle.
	vec2 bottom=fract(p*4.39+.334*n.xz+vec2(.103*fall,.09*bounce));
	float grout=min(.5-abs(.5-bottom.x),.5-abs(.5-bottom.y));
	float visible=1.-smoothstep(.019,.097,length(fwidth(p)));
	vec3 deep=vec3(.073,.296,.298)*(.961+.086*wave+.093*bounce);
	deep*=1.-.27*visible*(1.-smoothstep(.0,.066,grout));
	float bowl=local.y>.242?1.41:6.59;
	float edge=local.y>.242?r:max(abs(p.x),abs(p.y));
	vec3 pool=mix(deep,sky*vec3(.783,.926,1.),.206+.609*rim*rim);
	float core=local.y>.242?.48:1.48;
	pool*=.708+.292*smoothstep(.0,.761,min(bowl-edge,r-core));
	float caustic=smoothstep(.672,.95,.369*wave+.415*fall+.291*bounce);
	pool+=vec3(.489,.737,.652)*caustic*visible;
	if(local.y>.338){
		// Thin arcs catch the sky and break up near the bottom.
		float foam=sin(25.*r+TIME*7.4)*.43+.5;
		float white=pow(1.-clamp(abs(dot(normalize(normal_world),eye)),.0,1.),1.7);
		pool=mix(vec3(.268,.534,.564),vec3(.997,.967,.858),.126+.582*white+.264*foam);
	}
	ALBEDO=pool*mix(vec3(1.),vec3(.704,.612,.738),dusk);
}
