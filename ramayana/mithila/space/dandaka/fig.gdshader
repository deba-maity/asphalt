shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled;
uniform sampler2D bark : source_color,filter_linear_mipmap,repeat_enable;
varying vec3 key;
varying float leaves;

void vertex(){
	leaves=COLOR.a;
	vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 sun=normalize(vec3(-.36,.73,.56));
	vec3 tone=OUTPUT_IS_SRGB ? pow(max(vec3(.0),COLOR.rgb),vec3(.4545)) : COLOR.rgb;
	// SurfaceTool already receives the painted tones in sRGB.
	if(leaves<.51) tone=COLOR.rgb*vec3(.707,.706,.768);
	else tone=COLOR.rgb*vec3(.91,1.061,.849);
	float direct=smoothstep(-.81,.95,dot(n,sun));
	key=tone*mix(vec3(.56,.584,.624),vec3(1.18,1.16,1.05),direct);
	if(leaves>.51){
		VERTEX.x+=.041*UV.y*sin(TIME*2.91+VERTEX.z*3.41);
		key+=tone*.29*abs(dot(n,sun));
	}
}

void fragment(){
	vec2 p=UV;
	if(leaves>.51){
		float edge=abs(p.x-.5);
		float central=1.-smoothstep(.0,.039,edge);
		ALBEDO=key*(1.11-.48*edge+.047*cos(61.*(p.y-edge*.398)))+central*vec3(.076,.07,.024);
	}else{
		vec2 wood=vec2(p.x+.016*sin(8.*p.y+.4*p.x),p.y);
		float ridge=texture(bark,wood).g;
		float furrow=texture(bark,wood*vec2(2.61,2.17)+vec2(.192,.11)).r;
		float grain=.547+.92*ridge+.417*furrow;
		float moss=smoothstep(.47,.81,ridge+furrow*.387);
		ALBEDO=key*grain*(1.-moss*vec3(.18,.05,.12))+.034*key.g;
	}
}
