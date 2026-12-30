shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform vec3 dye:source_color;
uniform bool wood;
uniform bool metal;
varying vec3 point;
void vertex(){point=VERTEX;}
float grain(vec2 p) {
 vec3 q=fract(vec3(p.xyx)*vec3(.1027,.1089,.1148));
 q+=dot(q,q.yzx+17.53);
 return fract((q.x+q.y)*q.z);
}
void fragment(){
 vec3 n=normalize(NORMAL);
 vec3 v=normalize(VIEW);
 if(dot(n,v)<0.)n=-n;
 vec2 chart=point.xy+vec2(.682,.219)*point.z;
 float fleck=grain(floor(chart*1177.))-.5;
 float knots=grain(floor(chart*265.))-.5;
 float u=chart.x*3190.+sin(chart.y*81.)*1.3;
 float w=chart.y*2963.+cos(chart.x*78.)*.82;
 float fade=1.-smoothstep(1.3,5.,max(fwidth(u),fwidth(w)));
 float thread=fade*(sin(u)*.047+sin(w)*.063);
 float line=chart.x*593.+9.*sin(point.y*17.+point.z*79.)+.85*knots;
 if(wood)thread=.09*sin(line)*(1.-smoothstep(1.,4.,fwidth(line)))+.09*knots;
 vec3 key=normalize(vec3(.68,.67,.71));
 vec3 edge=normalize(vec3(-.88,.32,-.34));
 float under=.32+.54*max(0.,dot(n,normalize(vec3(-.83,.03,.61))));
 float warm=clamp(dot(n,key)+.14,0.,1.);
 float rim=pow(max(.0,dot(n,edge)),3.);
 vec3 lighting=vec3(.28,.31,.42)*under+vec3(1.07,.956,.791)*warm+rim*vec3(.92,.51,.24);
 float sheen=pow(max(0.,dot(n,normalize(key+v))),metal?29.:wood?18.:8.);
 vec3 finish=metal?vec3(.591,.411,.245):wood?vec3(.074,.045,.028):vec3(.063,.043,.037);
 ALBEDO=dye*lighting*(1.+.123*fleck+thread)+finish*(sheen+.71*rim);
}
