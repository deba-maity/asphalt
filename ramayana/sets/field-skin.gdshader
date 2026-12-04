shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform sampler2D pigment : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 cell_size=vec2(.25,.5);
uniform vec3 sunlight=vec3(-.51,.75,.43);
uniform float finish=0.0;
#include "res://sets/grove-canopy-light.gdshaderinc"
varying vec3 illumination;
varying float sheen;
void vertex(){
	vec3 N=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	float direct=dot(N,sunlight);
	float key=mix(max(direct,0.),smoothstep(-.16,.73,direct),.38);
	float wrap=step(.14,COLOR.a)*(1.-step(.36,COLOR.a));
	float sun=canopy_sun((MODEL_MATRIX*vec4(VERTEX,1.)).xyz);
	illumination=vec3(.54,.62,.65)*(.88+.12*N.y)*mix(.93,1.,sun)+vec3(.80,.74,.54)*key*mix(.49,1.,sun);
	illumination+=vec3(.13,.20,.22)*max(0.,dot(N,vec3(-.55,.35,-.76)));
	illumination+=wrap*vec3(.13,.071,.044)*(1.-smoothstep(-.74,.49,direct));
	vec3 eye=normalize(CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz);
	float edge=1.-clamp(dot(N,eye),0.,1.);
	sheen=edge*edge*edge*smoothstep(-.18,.70,direct)*(.59+.20*step(.4,COLOR.a));
}
void fragment(){
	const float used=.953125;
	vec2 tile=cell_size*used;
	vec2 uv=UV2+(fract(UV)-.5)*tile;
	vec3 thread=textureGrad(pigment,uv,dFdx(UV)*tile,dFdy(UV)*tile).rgb;
	vec3 color=thread*COLOR.rgb*illumination+sheen*(vec3(.15,.11,.055)+.15*thread);
	float luma=dot(color,vec3(.2126,.7152,.0722));
	ALBEDO=mix(vec3(luma),color,1.07);
}
