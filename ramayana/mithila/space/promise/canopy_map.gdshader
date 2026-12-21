shader_type canvas_item;
render_mode unshaded,blend_add;

uniform sampler2D crowns:filter_linear_mipmap,repeat_disable;
varying vec3 code;
void vertex(){
	vec2 q=VERTEX+.5;
	float turn=round(INSTANCE_CUSTOM.x*4.);
	vec2 tile=vec2(mod(turn,2.),floor(turn*.5));
	UV=(tile+clamp(q,.009,.991))*.5;
	code=vec3(INSTANCE_CUSTOM.yz,max(abs(q.x-.5),abs(q.y-.5)));
}
void fragment(){
	vec2 sample_value=texture(crowns,UV).rg;
	vec2 delta=abs(fract(2.*UV)-vec2(.5));
	float rim=1.-smoothstep(.43,.49,max(delta.x,delta.y));
	float block=mix(sample_value.g,sample_value.r,code.x)*rim;
	COLOR=vec4(block,block*code.y,0.,1.);
}
