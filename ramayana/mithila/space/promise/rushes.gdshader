shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float stream_height = -.18;
uniform bool garden = false;
uniform sampler2D cover_map : filter_linear_mipmap, repeat_disable;
varying vec3 pigment;
varying vec2 cover;

// The tips follow the same gusts as the canopy. A pad's vertical offset
// uses the channel wave function so the leaves can ride the water.
void vertex() {
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 eye=CAMERA_POSITION_WORLD-p;
	vec3 sun=normalize(vec3(-.364,.743,.561));
	vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	float light=.68+.27*abs(dot(n,sun));
	float gust=sin(dot(p.xz,vec2(.442,.731))+TIME*.903);
	float curl=sin(dot(p.xz,vec2(1.049,-1.378))+TIME*1.697);
	if(COLOR.a>.6){
		float wave=.012*sin(p.x*1.16-p.z*1.36-TIME*2.)+.006*cos(p.x*.61+p.z*1.7+TIME*1.8);
		float target=abs(p.z+7.)<16.?stream_height:-.18;
		if(garden)VERTEX.y+=.51*wave;
		else VERTEX.y+=(target-MODEL_MATRIX[3].y+wave+.008)/length(MODEL_MATRIX[1].xyz);
		VERTEX.xz+=vec2(.028,.011)*(gust+.4*curl);
		light+=.154;
	}else{
		float height=max(0.,VERTEX.y);
		VERTEX.xz+=height*height*vec2(.159,.068)*(gust+.376*curl);
		float rim=pow(max(0.,dot(-normalize(eye),sun)),4.);
		light+=.21*height+.37*rim;
	}
	float haze=smoothstep(18.,51.,length(eye));
	pigment=mix(COLOR.rgb*light,vec3(.605,.71,.744),.214*haze);
	cover=p.xz/192.+.5;
}
void fragment(){
	float canopy=texture(cover_map,cover).r;
	ALBEDO=pigment*mix(vec3(1.),vec3(.54,.625,.73),canopy);
}
