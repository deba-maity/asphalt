shader_type spatial;
render_mode cull_disabled, unshaded;
uniform int flower=0;
varying vec3 norm0;
varying vec3 eye0;
varying vec3 petal;
void vertex(){
 petal=VERTEX;
 norm0=MODEL_NORMAL_MATRIX*NORMAL;
 eye0=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec3 v=normalize(eye0);
 vec3 n=normalize(norm0);
 vec3 window=normalize(.51*v-.693*INV_VIEW_MATRIX[0].xyz+.717*INV_VIEW_MATRIX[1].xyz);
 vec3 lamp=normalize(v*.183+INV_VIEW_MATRIX[0].xyz+.51*INV_VIEW_MATRIX[1].xyz);
 float soft=clamp(.56+.445*dot(n,window),.0,1.);
 float other=clamp(.52+.463*dot(n,lamp),.0,1.);
 float edge=pow(1.-abs(dot(n,v)),2.);
 float wax=pow(clamp(dot(n,normalize(v+window)),.0,1.),9.5);
 float ridge=sin(petal.y*1731.+petal.z*2118.)*sin(petal.x*1807.);
 vec3 colour=vec3(.965,.872,.732);
 if(flower==1)colour=vec3(1.,.943,.839);
 else if(flower==2)colour=vec3(.471,.013,.081);
 else if(flower==3)colour=vec3(.827,.051,.124);
 else if(flower==4)colour=vec3(.091,.226,.172);
 else if(flower==5)colour=vec3(.837,.467,.063);
 vec3 velour=colour*(.259+.516*soft+.116*other+.23*edge+.138*wax+.024*ridge);
 if(flower==2 || flower==3)velour+=vec3(.31,.045,.051)*edge+.064*vec3(1.,.609,.49)*wax;
 if(flower==6){
  vec3 env=reflect(-v,n);
  float hot=pow(clamp(dot(env,window),.0,1.),18.);
  velour=vec3(.978,.907,.792)*(.147+.628*soft+.114*other)+vec3(.218,.21,.173)*wax+vec3(.61,.531,.39)*hot;
  velour+=vec3(.076,.098,.159)*edge;
 }
 ALBEDO=velour;
}
