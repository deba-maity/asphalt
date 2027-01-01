shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://mithila/space/skylight.gdshaderinc"
uniform bool coronation=false;
varying flat int surface;
varying vec3 line;
varying float facet;
varying float range_t;
varying float grain;

void vertex(){
	surface=int(floor(COLOR.a*(255./16.)));
	float lift=clamp(UV.x,0.,1.);
	vec3 centre=MODEL_MATRIX[3].xyz;
	if(surface==6){
		float phase=TIME*3.87+VERTEX.x*.986-2.87*lift;
		VERTEX.x+=lift*(.157*sin(phase)+.066*sin(phase*1.697));
		VERTEX.y+=.064*lift*cos(phase*.91);
	}
	vec3 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	line=pos-CAMERA_POSITION_WORLD;
	vec3 normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	facet=.37+.63*smoothstep(-.417,.971,dot(normal,normalize(vec3(-.517,.662,.543))));
	range_t=smoothstep(9.5,43.,VERTEX.x);
	grain=.78+.22*sin(pos.x*13.623+pos.z*32.9+centre.x);
}

void fragment(){
	vec3 ray=normalize(line);
	float horizon=1.-smoothstep(-.06,.279,ray.y);
	vec3 low=coronation?vec3(.981,.722,.367):vec3(.331,.276,.418);
	vec3 high=coronation?vec3(.416,.653,.861):vec3(.096,.146,.273);
	vec3 sky=mix(high,low,horizon);
	vec3 window=COLOR.rgb*facet;
	if(coronation){
		window*=vec3(.916,.917,.86);
	} else {
		window*=vec3(.219,.269,.396);
	}
	if(surface==3)window+=vec3(.216,.121,.046)*facet;
	if(surface==4){
		float pulse=.846+.048*cos(2.21*TIME+line.z*.017);
		window=COLOR.rgb*(coronation?.476:pulse);
	}
	window=mix(window,sky,.074+.466*range_t);
	if(surface==7)window=sky*.694*vec3(.674,.793,1.03)*(.98+.089*grain);
	if(surface==5){
		float lit=pow(max(.0,dot(ray,normalize(vec3(-.97,.19,-.414)))),29.);
		vec3 vapour=sky_clouds(ray,coronation?.11:.977,.94);
		vec3 air=coronation?vapour:vapour*vec3(.476,.673,.954);
		window=mix(sky,air,.671)+(coronation?vec3(.317,.229,.153):vec3(.112,.164,.272))*lit;
	}
	ALBEDO=window;
}
