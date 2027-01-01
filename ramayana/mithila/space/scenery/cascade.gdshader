shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
#include "res://mithila/space/promise/air.gdshaderinc"

uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D water : filter_linear_mipmap, repeat_enable;
uniform float evening = .0;
uniform bool cliff = false;
uniform float swell = .0;
varying vec3 p;
varying vec3 view_ray;

void vertex(){
	if(COLOR.r>.5) {
		float run=UV.y/(COLOR.b*2.);
		float variation=sin(UV.x*19.+TIME*3.71+COLOR.g*13.2);
		VERTEX.z+=variation*.066*run;
		VERTEX.x+=sin(UV.y*6.11-TIME*4.17)*.047*run;
		if(cliff){
			float depth=VERTEX.y;
			VERTEX.x+=.184*run*sin(UV.x*9.67+swell*3.41-depth*1.553);
			VERTEX.z+=.119*variation*run;
		}
	} else if(COLOR.g>.5) {
		// Lower plunge pool and upper shelf. Keep the lake's wet line
		// at its actual world height even when the cascade is scaled.
		if(VERTEX.y<.0) VERTEX.y=-.099/max(.12,length(MODEL_MATRIX[1].xyz));
	}
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	view_ray=p-CAMERA_POSITION_WORLD;
}

void fragment(){
	float timer=TIME/sqrt(max(.3,length(MODEL_MATRIX[1].xyz)));
	vec3 tint=vec3(.0);
	float opacity=.0;
	if(COLOR.r>.5) {
		float age=UV.y-COLOR.g*2.07-timer;
		float run=UV.y/(COLOR.b*2.);
		vec2 lane=vec2(UV.x+COLOR.g,age);
		vec2 ripple=texture(water,lane*vec2(1.133,.519)).rg-.5;
		float drift=sin(UV.x*31.617+age*7.081);
		float u=UV.x+.012*drift+.103*ripple.y;
		vec3 froth=texture(grain,vec2(u*1.46,age*.54)).rgb;
		float streak=sin(73.61*u+2.271*age+sin(31.57*u+COLOR.g)*.41);
		float streams=smoothstep(-.54,.56,.138*streak+1.24*ripple.x+3.21*(froth.g-.431));
		float thread=.52+.29*streams+.061*drift;
		float gap=1.-smoothstep(.38,.528,abs(u-.5)+ripple.x*.053);
		float broken=smoothstep(.582,1.,run+froth.g*.116);
		vec3 back=vec3(.126,.342,.389);
		vec3 white=vec3(.78,.879,.871);
		tint=mix(back,white,clamp(thread*.811+.183*broken,.0,1.));
		tint*=.75+.21*run+.36*froth.g;
		opacity=gap*(.61+.251*streams+.1*broken);
		if(cliff){
			float ribbons=.49+.51*sin(34.*u-5.1*age+drift+1.8*ripple.y);
			opacity*=.63+.32*ribbons;
			tint+=vec3(.29,.44,.53)*ribbons*broken;
		}
	} else if(COLOR.g>.5) {
		// Vortices on the quiet shelf and an expanding ring of bubbles
		// around the foot of the cascade.
		vec2 wake=texture(water,UV*.471+vec2(.051,-.201)*timer).rg-.5;
		float dust=texture(grain,UV*.84-wake*.265+vec2(.046,.034)*timer).g-.41;
		float radius=length(UV+vec2(.042,.0)+wake*.171);
		float ring=sin(radius*23.413-timer*7.918+14.37*dust);
		float churn=smoothstep(.014,.195,dust+.134*ring+.193*wake.y);
		float apron=1.-smoothstep(.39,.979,radius+.11*ring);
		tint=mix(vec3(.163,.472,.436),vec3(.89,.911,.864),.267+.664*churn);
		opacity=apron*(.59+.31*churn);
	} else {
		vec2 uv=UV*.5+.5;
		float veil=texture(grain,uv*vec2(.937,.78)+vec2(.04,-.26)*timer).g;
		float cloud=1.-smoothstep(.18,.97,length(UV*vec2(1.,.88)+vec2(.0,.29)));
		tint=vec3(.711,.866,.893);
		opacity=cloud*smoothstep(.18,.524,veil)*.41;
		if(cliff)opacity*=1.947;
	}
	float haze=woodland_fog(length(view_ray),p.y);
	vec3 air=woodland_light(evening,.167);
	ALBEDO=mix(tint*mix(vec3(1.),vec3(.379,.493,.688),evening),air,haze);
	ALPHA=opacity;
}
