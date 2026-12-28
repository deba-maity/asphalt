shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform vec3 tint:source_color;
uniform bool ember=false;
varying vec3 p;
void vertex(){
 p=VERTEX;
 if(ember)VERTEX.x+=.059*VERTEX.y*sin(TIME*5.16+VERTEX.y*27.);
}
void fragment(){
 float cont=abs(dot(normalize(NORMAL),normalize(VIEW)));
 float f=sin(39.*p.y+2.*cos(p.x*45.)-TIME*5.65)*.046;
 vec3 light=tint*(.907+.263*cont+f)+vec3(.527,.456,.365)*pow(cont,6.);
 if(ember)light=vec3(1.,.31,.053)*(.74+.261*cont+f)+vec3(.42,.416,.16)*smoothstep(.0,.864,cont);
 ALBEDO=light;
}
