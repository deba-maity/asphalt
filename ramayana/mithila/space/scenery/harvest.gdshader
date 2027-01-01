shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled;

uniform sampler2D skin : source_color,filter_linear_mipmap,repeat_enable;
uniform float dusk = .0;
uniform bool crown = false;
varying vec3 facing;
varying vec3 sight;
varying flat int coat;

void vertex(){
	facing=MODEL_NORMAL_MATRIX*NORMAL;
	sight=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	coat=int(floor(COLOR.a*(255./16.)));
}

void fragment(){
	vec3 n=normalize(facing);
	vec3 view=normalize(sight);
	vec3 sun=normalize(vec3(-.37,.74,.56));
	float day=smoothstep(-.61,.974,dot(n,sun));
	vec3 hue=COLOR.rgb;
	vec3 shine=vec3(.0);
	if(crown && coat==0){
		// The smaller cluster shares the orchard mesh. Use its yellow
		// and green pigments as ripeness hints, then shade the shoulder.
		float fresh=smoothstep(.364,.814,COLOR.g/COLOR.r);
		float green=smoothstep(.21,.991,n.y+.19*fresh);
		hue=mix(vec3(.911,.447,.081),vec3(.881,.629,.121),fresh);
		hue=mix(hue,vec3(.448,.581,.193),green*.691);
		float reflection=pow(max(.0,dot(n,normalize(sun+view))),19.);
		shine=vec3(.163,.136,.079)*reflection;
	}
	if(coat==13){
		// The green shoulder warms toward a red cheek, with a faint
		// bloom and a small soft reflection on the waxy peel.
		vec2 uv=vec2(cos(6.28318*UV.x),UV.y);
		float noise=texture(skin,uv*vec2(.897,1.526)).g;
		float green=1.-smoothstep(.013,.391,UV.y+.24*(noise-.5));
		float blush=smoothstep(.61,1.,sin(6.28318*UV.x)+.274*noise);
		blush*=1.-smoothstep(.179,.728,abs(UV.y-.164));
		hue=mix(hue,vec3(.642,.697,.217),green*.768);
		hue=mix(hue,vec3(.949,.209,.136),blush*.739);
		hue*=.842+.178*noise;
		float highlight=pow(max(.0,dot(n,normalize(sun+view))),28.);
		float edge=pow(1.-clamp(dot(n,view),.0,1.),3.);
		shine=vec3(.652,.562,.341)*(.326*highlight+.289*edge+.049*day);
	}
	vec3 indirect=vec3(.573,.532,.497)+.089*n.y;
	vec3 light=mix(indirect,vec3(1.144,1.037,.897),day);
	ALBEDO=(hue*light+shine)*mix(vec3(1.),vec3(.967,.882,.814),dusk*.69);
}
