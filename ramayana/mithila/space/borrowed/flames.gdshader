shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

varying float progress;
varying float energy;
varying float edge;

// The roots stay inside the lamp, including when the scene's parent turns.
// All fourteen lanterns share one mesh. Their different phases come from
// the installation positions and the offset around the rim.
void vertex(){
	vec3 origin=MODEL_MATRIX[3].xyz;
	float age=UV.x;
	float seed=dot(origin.xz,vec2(.831,2.871))+UV.y*25.76;
	float tick=TIME*8.13+seed;
	float gust=sin(tick+2.1*age)*.667+.33*sin(tick*2.397-age*3.21);
	float lift=age*age;
	VERTEX.x+=lift*(.21*gust+.154*sin(TIME*4.517+seed*.569));
	VERTEX.z+=lift*.149*cos(1.47*tick-4.613*age);
	VERTEX.y+=lift*gust*(.178+.081*UV.y);
	vec3 ray=normalize(CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz);
	progress=age;
	energy=.91+gust*.093;
	edge=abs(dot(ray,normalize(MODEL_NORMAL_MATRIX*NORMAL)));
}

void fragment(){
	float hot=clamp(edge*.491+.616-progress*.937,0.,1.);
	vec3 amber=mix(vec3(.957,.166,.022),vec3(1.18,.681,.099),hot);
	vec3 flame=mix(amber,vec3(1.321,1.117,.678),smoothstep(.367,.863,hot));
	vec3 base=mix(vec3(.596,.168,.114),vec3(1.,.493,.214),edge);
	ALBEDO=mix(base,flame,smoothstep(.0,.192,progress))*energy;
}
