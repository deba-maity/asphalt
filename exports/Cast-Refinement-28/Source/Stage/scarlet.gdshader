shader_type spatial;
render_mode cull_disabled, unshaded, fog_disabled;
varying vec3 axis;
varying vec3 eye;
void vertex(){
 axis=MODEL_NORMAL_MATRIX*NORMAL;
 eye=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 VERTEX.x+=smoothstep(.1,1.,UV.y)*.014*sin(TIME*1.341+UV.y*7.+UV.x);
}
void fragment(){
 vec3 n=normalize(axis);
 vec3 v=normalize(eye);
 vec3 l=normalize(v*.4+INV_VIEW_MATRIX[1].xyz*.8-INV_VIEW_MATRIX[0].xyz*.937);
 float a=abs(dot(n,l));
 float b=pow(1.-abs(dot(v,n)),3.);
 vec2 w=UV*vec2(17.,21.);
 vec2 p=fract(w)-.5;
 float pattern=sin(atan(p.y,p.x)*5.)*.061+.179;
 float floret=1.-smoothstep(pattern-.031,pattern+.01,length(p));
 float d=min(1.-UV.y,min(UV.x,1.-UV.x));
 float line=1.-smoothstep(.001,.0028,abs(d-.036));
 float edge=1.-smoothstep(.023,.027,d);
 float border=mod(floor(w.x)+floor(w.y),2.);
 float thread=max(max(floret*border,line),edge*(.7+.3*cos(d*1431.)));
 vec3 silk=vec3(.529,.048,.097)*(.298+.73*a+.29*b);
 vec3 gold=vec3(1.,.641,.257)*(.49+.576*a+.38*b);
 ALBEDO=mix(silk,gold,thread*.754);
}