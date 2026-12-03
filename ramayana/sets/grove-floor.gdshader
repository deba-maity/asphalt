shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D litter : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D clay : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D surface_normal : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D alluvium : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D canopy_light : repeat_disable, filter_linear;
varying vec3 ground;
void vertex(){ ground=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment(){
	vec2 p=ground.xz;
	float bend=1.72*sin(p.y*.21)-.86*cos(p.y*.34);
	float edge=abs(p.x-bend)+.42*sin(p.y*.81+p.x*.73);
	float tread=1.-smoothstep(.65,2.76,edge);
	vec3 a=texture(litter,p*.36+vec2(.24,.59)).rgb;
	vec3 b=texture(clay,mat2(vec2(.89,.45),vec2(-.45,.89))*p*.43).rgb;
	vec3 base=mix(a,b,tread*.89);
	float mask=texture(canopy_light,(p+vec2(24.,60.))/vec2(48.,72.)).r;
	vec3 n=texture(surface_normal,p*.36).rgb*2.-1.;
	float relief=clamp(.91+dot(n.xy,vec2(-.16,.24)),.68,1.12);
	vec3 tone=mix(vec3(.37,.47,.48),vec3(1.14,1.045,.87),smoothstep(.23,.95,mask));
	float distant=smoothstep(24.,85.,length(VERTEX));
	vec3 floor_color=base*tone*relief;
	if(p.y> -27.4 && p.y< -22.5){
		float centre=-24.92+.63*sin(p.x*.5)+.11*sin(p.x*2.1);
		float bank=abs(p.y-centre)-(.87+.19*cos(p.x*.42));
		float gravel=1.-smoothstep(.0,.49+.09*sin(p.x*4.3),bank);
		vec3 stones=texture(alluvium,p*.84).rgb*mix(vec3(.73,.80,.71),vec3(1.13,1.06,.86),mask);
		floor_color=mix(floor_color,stones,gravel*.96);
	}
	ALBEDO=mix(floor_color,vec3(.25,.32,.30),distant*.47);
}
