shader_type spatial;
render_mode cull_disabled, unshaded, fog_disabled;
varying vec3 n;
varying vec3 v;
varying vec3 petal;
void vertex(){
 n=MODEL_NORMAL_MATRIX*NORMAL;
 v=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 petal=VERTEX;
}
void fragment(){
 vec3 normal=normalize(n);
 vec3 view=normalize(v);
 vec3 light=normalize(-INV_VIEW_MATRIX[0].xyz*.66+view*.36+INV_VIEW_MATRIX[1].xyz*.94);
 float wrap=.45+.55*clamp(.45+.55*dot(normal,light),.0,1.);
 float fres=pow(1.-abs(dot(normal,view)),2.);
 float vein=sin(132.*atan(petal.z,petal.x)+petal.y*77.);
 float green=1.-step(COLOR.g,COLOR.r);
 vec3 hue=pow(max(vec3(0.),COLOR.rgb),vec3(.78));
 hue=mix(vec3(.987,.117,.303),vec3(1.,.834,.652),clamp(hue.g*1.21,.0,1.))*(.757+.363*hue.r)*(1.-green)+vec3(.129,.351,.136)*green;
 ALBEDO=hue*(wrap+.047*vein)+vec3(.36,.202,.142)*fres;
}
