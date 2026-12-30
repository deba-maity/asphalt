shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float facet = 0.;
varying vec3 world;
varying vec3 blade;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 blade=VERTEX;
}
void fragment(){
 vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
 vec3 v=normalize(CAMERA_POSITION_WORLD-world);
 vec3 r=reflect(-v,n);
 float line=r.y*.7+dot(r,vec3(.24,.03,.44))+.19*blade.y;
 float glow=exp(-pow(abs(line-.205)*18.,2.));
 float ray=exp(-pow(abs(line+.024)*9.,2.));
 float highlight=.22+.78*pow(abs(r.y),.63);
 vec3 cold=mix(vec3(.258,.295,.351),vec3(.737,.871,.99),smoothstep(-.525,.014,line));
 vec3 gold=vec3(.916,.642,.333)*ray;
 vec3 metal=cold*(.72+.09*sin(line*41.))+gold*.62+vec3(1.,.913,.713)*glow*.93;
 float wave=sin(1167.*blade.x+sin(683.*blade.x+39.*blade.y)*3.4+blade.y*43.);
 float groove=1.-smoothstep(.0,.0023,abs(blade.x-.002+.016*blade.y-.158*pow(max(.0,blade.y-.059),2.72)));
 vec3 body=metal*mix(.823,1.061,highlight)*(1.+.033*wave)+vec3(.034,.046,.07)*groove;
 if(facet>.5)body*=vec3(.457,.51,.597);
 if(facet>1.5)body=mix(vec3(.614,.692,.739),vec3(.981,.986,.962),smoothstep(-.2,.19,line))+vec3(.76,.607,.477)*glow;
 float flare=pow(max(.0,1.-abs(blade.y-.355)),45.);
 ALBEDO=body+vec3(.18,.164,.13)*flare+.12*pow(1.-abs(dot(n,v)),3.);
}
