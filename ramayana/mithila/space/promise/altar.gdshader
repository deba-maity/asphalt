shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled;
#include "res://mithila/space/promise/lamplight.gdshaderinc"
uniform sampler2D grain : filter_linear, repeat_enable;
varying vec3 point;
varying vec3 normal;
varying vec3 sun;
void vertex(){
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	sun=vec3(.045*sin(TIME*4.11),.766+.055*sin(TIME*5.12),-1.25);
}
float relief(float x,float width,float pixel) {
	return 1.-smoothstep(width-pixel,width+pixel,x);
}
void fragment(){
	vec3 n=normalize(normal);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-point);
	vec3 ray=normalize(sun-point);
	float id=UV2.x;
	vec2 p=vec2(point.x+point.z,point.y);
	if(n.y>.97)p=point.xz;
	float grit=texture(grain,p*10.77).x;
	float vein=texture(grain,p*vec2(1.31,3.11)+.042*grit).x;
	float speckle=texture(grain,p*22.41).x;
	vec2 q=vec2(fract(UV.x)-.5,UV.y);
	float px=max(.017,length(fwidth(UV))*.46);
	float mask=1.-smoothstep(.18,.43,px);
	float glaze=.0;
	float dark=.0;
	float inlay=.0;
	// Three registers of leaves, a lozenge and punched round marks.
	if(id>2.5&&id<3.5){
		float leaf=abs(q.x)+.74*(q.y-.46)*(q.y-.46)+q.y*.133;
		glaze=relief(leaf,.34,px);
		inlay=relief(abs(q.x),.039,px)*smoothstep(.19,.42,q.y);
		dark=relief(abs(.39-leaf),.083,px);
	}else if(id>3.5&&id<4.5){
		float d=abs(q.x)*1.34+abs(q.y-.5);
		float rim=length((q-vec2(.0,.5))*vec2(1.22,1.));
		glaze=relief(abs(d-.41),.063,px)+relief(rim,.17,px);
		dark=relief(abs(d-.29),.065,px);
		inlay=relief(rim,.069,px);
	}else if(id>4.5&&id<5.5){
		vec2 b=vec2(fract(UV.x*3.)-.5,q.y-.5);
		float d=length(b);
		glaze=relief(d,.371,px*1.71);
		dark=relief(abs(d-.39),.061,px*1.71);
	}
	glaze=mask*glaze;
	float chiselled=.086*grit+.115*vein+.054*speckle;
	float worn=.0;
	if(id>.5&&id<1.5)worn=.94;
	if(id>5.5)worn=.61;
	float cavity=id>1.5&&id<2.5?.448:1.;
	float metal=clamp(worn+.76*glaze,.0,1.);
	vec3 stone=vec3(.418,.163,.086)*(.69+2.22*chiselled);
	vec3 gold=vec3(.747,.383,.114)*(.78+1.76*chiselled);
	vec3 base=mix(stone,gold,metal);
	base=mix(base,vec3(.864,.635,.34),inlay*mask);
	float polish=pow(max(.0,dot(n,normalize(ray+eye))),9.+metal*18.);
	float up=smoothstep(-.27,.83,n.y);
	float direct=max(.0,dot(n,ray));
	float skim=.6+.4*max(.0,dot(n,normalize(vec3(-.61,.22,.648))));
	float horizon=smoothstep(.005,.19,point.y);
	vec3 dusk=vec3(.446,.463,.597)*skim;
	vec3 fire=vec3(1.15,.737,.314)*flutter(TIME);
	float flux=.16+.18*up+direct*(.75-.28*metal);
	vec3 lit=base*(dusk+flux*fire);
	lit+=fire*metal*(.49*polish+glaze*(.191+.37*q.y));
	lit*=cavity*(1.-.44*mask*dark)*(.68+.32*horizon);
	ALBEDO=lit;
}
