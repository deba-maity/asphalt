shader_type spatial;
render_mode unshaded, cull_disabled;
// The performance and the body use the same bounced light. Keep the
// eye highlights narrow and let the cloth pick up a warm edge.
uniform sampler2D surface_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 dye=vec3(1.);
uniform int piece=0; // torso, silk, tail, face, cornea
uniform float evening=0.;
varying vec3 position;
void vertex(){
 position=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float sat(float n){return clamp(n,0.,1.);}
void fragment(){
 vec3 raw=texture(surface_map,UV).rgb;
 vec3 albedo=OUTPUT_IS_SRGB?pow(max(vec3(.0),raw),vec3(2.2)):raw;
 vec3 n=normalize(NORMAL);
 if(piece==0 || piece==3){
  vec2 pore=texture(relief,UV).rg*2.-1.;
  n=normalize(n+(TANGENT*pore.x-BINORMAL*pore.y)*.134);
 }
 n=normalize(mat3(INV_VIEW_MATRIX)*n);
 vec3 v=normalize(CAMERA_POSITION_WORLD-position);
 n*=sign(dot(n,v));
 vec3 up=vec3(.0,1.,.0);
 vec3 across=normalize(cross(v,up)+vec3(.0001));
 vec3 sun=normalize(vec3(-.445,.74,.514));
 vec3 soft=normalize(.71*v+.57*up+.63*across);
 vec3 key=normalize(.49*sun+.84*soft);
 vec3 kick=normalize(-.48*v+.32*up-.765*across);
 float rim=pow(sat(dot(n,kick)),2.6);
 float facing=sat(dot(n,v));
 float sheen=pow(1.-facing,3.);
 float diffuse=sat((dot(n,key)+.21)/1.21);
 float bounce=sat(dot(n,-up));
 float cut=sat(dot(n,soft));
 float eye=piece==4?1.:.0;
 float flesh=piece==0 || piece==3?1.:.0;
 vec3 reflected=reflect(-v,n);
 float highlight=pow(sat(dot(reflected,soft)),mix(18.,148.,eye));
 float glint=pow(sat(dot(reflected,key)),mix(11.,243.,eye));
 vec3 tex=albedo*dye*COLOR.rgb;
 if(piece==0)tex*=vec3(1.46,1.333,1.25);
 if(piece==3)tex*=vec3(.951,.971,.966);
 if(flesh>.5)tex=mix(tex,vec3(.345,.136,.072),COLOR.a*.956);
 vec3 fill=vec3(.423,.398,.407)+vec3(.191,.072,.031)*bounce;
 vec3 direct=vec3(.704,.652,.597)*diffuse+.178*cut;
 vec3 lit=tex*(fill+direct+vec3(.60,.32,.095)*rim);
 float access=sat(dot(tex,vec3(1.37,1.39,.97)));
 lit+=vec3(.91,.79,.633)*(.062*highlight+.037*glint+.042*sheen)*access*(.62+.61*flesh);
 lit+=vec3(1.,.627,.241)*rim*(.047+.088*access);
 lit+=vec3(.93,.94,.96)*(highlight*.88+.34*glint)*eye;
 if(eye>.5){
  float iris=1.-smoothstep(.0,.47,length(UV-.5));
  float light=exp(-pow(length((UV-vec2(.461,.433))*26.),2.));
  lit+=vec3(.83,.814,.758)*light*iris;
 }
 lit*=mix(vec3(1.),vec3(.491,.451,.591),evening);
 ALBEDO=OUTPUT_IS_SRGB?pow(max(vec3(.0),lit),vec3(.4545)):lit;
}