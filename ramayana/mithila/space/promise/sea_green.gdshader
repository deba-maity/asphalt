shader_type spatial;
render_mode unshaded,shadows_disabled,cull_disabled;

uniform sampler2D lacquer:source_color,repeat_enable,filter_linear_mipmap;
uniform int finish=0;
uniform float light=0.;
varying vec3 normal;
varying vec3 sight;

void vertex(){
	normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	sight=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
	vec3 eye=normalize(sight);
	vec3 n=normalize(normal);
	if(dot(n,eye)<0.)n=-n;
	vec3 sun=normalize(vec3(-.38,.86,.64));
	float edge=1.-max(0.,dot(eye,n));
	float along=UV.y;
	float rings=abs(fract(along*26.)-.5);
	float scroll=.5+.5*cos(25.13274*UV.x+1.51*sin(93.*along));
	float fillet=1.-smoothstep(.057,.097,abs(fract(along*9.+.2)-.5));
	float gilt=max(fillet,smoothstep(.88,.95,scroll)*smoothstep(.13,.24,along));
	gilt=max(gilt,1.-smoothstep(.141,.146,along));
	gilt=max(gilt,smoothstep(.72,.73,along));
	vec3 gold=mix(vec3(.42,.156,.035),vec3(1.,.673,.224),.5+.5*scroll);
	vec3 body=mix(vec3(.009,.067,.082),vec3(.054,.298,.232),.86*scroll);
	if(finish==1){
		gilt=step(.38,rings);
		body=vec3(.157,.032,.022);
	}
	if(finish==2){
		gilt=1.;
		gold=vec3(.92,.773,.411);
	}
	vec3 color=mix(body,gold,gilt);
	color*=.77+.69*texture(lacquer,UV*vec2(.75,1.713)).r;
	float point=pow(max(.0,dot(n,normalize(eye+sun))),22.);
	color*=.49+.79*max(.0,dot(n,sun));
	color+=vec3(1.,.72,.39)*(.32*edge*edge+.81*point)*(.4+gilt);
	color+=light*(.12+.43*gilt)*vec3(.85,.46,.17);
	ALBEDO=color;
}
