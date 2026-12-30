shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying float height;
void vertex(){
 height=clamp((VERTEX.y-.067)*20.,0.,1.);
 float t=TIME*7.42+VERTEX.x*117.;
 VERTEX.x+=.00341*height*height*sin(t+1.45*sin(t*.613));
 VERTEX.y+=.0021*height*cos(t*.337);
}
void fragment(){
 float wax=pow(abs(dot(NORMAL,VIEW)),.54);
 vec3 centre=mix(vec3(1.,.35,.032),vec3(1.,.935,.56),wax);
 ALBEDO=centre+vec3(.56,.274,.053)*height;
}
