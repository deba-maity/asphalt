shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D bed : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D canopy : filter_linear,repeat_disable;
uniform sampler2D grove : source_color,filter_linear_mipmap,repeat_disable;
uniform vec3 last_touch=vec3(1000.,1000.,-5.);
uniform float clock=0.;
uniform bool ripple_detail=false;
varying vec3 ground;
void vertex(){ground=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 p=ground.xz;
	float axis=-24.92+sin(p.x*.50)*.63+.11*sin(p.x*2.1);
	float radius=.87+.19*cos(p.x*.42);
	float depth=1.-smoothstep(.34,radius,abs(p.y-axis));
	float bar=smoothstep(.27,1.,length((p-vec2(-.95,-25.))/vec2(1.10,.59)));
	depth*=.22+.78*bar;
	float t=clock;
	float s=sin(p.x*9.6+p.y*4.1+t*2.15);
	float w=sin(p.x*4.4-p.y*12.2-t*2.5);
	vec2 d=p-last_touch.xy;
	float age=max(0.,t-last_touch.z);
	float radial=length(d)-age*.77;
	float ring=sin(radial*63.)*exp(-abs(radial)*14.)*max(0.,1.-age/1.47);
	vec2 bend=vec2(s*.34+w*.16,w*.37)+ring*normalize(d+vec2(.0001))*.48;
	float shade=texture(canopy,(p+vec2(24.,60.))/vec2(48.,72.)).r;
	vec3 pebble=texture(bed,p*.84+bend*.013*depth).rgb;
	pebble*=mix(vec3(.73,.80,.71),vec3(1.13,1.06,.86),shade);
	vec3 viewdir=normalize(CAMERA_POSITION_WORLD-ground);
	vec3 wave_normal=normalize(vec3(bend.x*.057,1.,bend.y*.067));
	vec3 ray=reflect(-viewdir,wave_normal);
	float fresnel=.12+.68*pow(1.-max(0.,dot(viewdir,wave_normal)),3.2);
	vec2 skyuv=vec2(.5+atan(ray.x,-ray.z)/6.283185,.61-asin(clamp(ray.y,-1.,1.))*.72);
	vec3 reflected=texture(grove,clamp(skyuv,vec2(.01),vec2(.99))).rgb;
	vec3 body=mix(pebble,vec3(.113,.214,.187),depth*.27);
	float glint=smoothstep(.67,.98,s*.45+w*.45+ring*.67)*(.28+.72*shade);
	if(ripple_detail){glint+=.15*smoothstep(.89,1.,sin(p.x*29.-p.y*21.+t*4.))*shade;}
	ALBEDO=mix(body,reflected*vec3(.88,1.,1.03),depth*fresnel)+vec3(.29,.27,.18)*glint*depth;
}