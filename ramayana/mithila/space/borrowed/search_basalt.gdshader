shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D stone : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 watcher;
uniform float age=0.;
uniform float sonar=-1.;
uniform float exit_z=-41.;
uniform bool stream=false;
varying vec3 pos;
varying vec3 pigment;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	pigment=COLOR.rgb;
}
void fragment(){
	vec2 uv=pos.xz*.48+pos.y*vec2(.39,.74);
	float rough=texture(stone,uv).r;
	float d=length(pos-watcher);
	float pool=1.-smoothstep(3.4,11.,d);
	float ripple=sonar<0. ? 0. : 1.-smoothstep(.03,.47,abs(d-sonar));
	float warm=1.-smoothstep(.0,8.8,pos.z-exit_z);
	float fill=.19+.64*pool+.21*warm;
	vec3 tint=pigment*(.43+.78*rough)*fill;
	tint+=vec3(.177,.525,.569)*ripple*.671;
	tint+=vec3(.43,.31,.102)*warm;
	if (stream){
		float white=pow(max(.0,sin(pos.z*7.2+age*4.9+rough*3.2+sin(pos.x*3.1))),4.);
		tint+=vec3(.123,.279,.341)*(.5+rough)+vec3(.62,.81,.841)*white;
	}
	ALBEDO=OUTPUT_IS_SRGB?tint:pow(max(tint,vec3(.001)),vec3(2.2));
}
