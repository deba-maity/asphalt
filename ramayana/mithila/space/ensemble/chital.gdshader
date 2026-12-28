shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled;
uniform sampler2D summer:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D antler:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D portrait:source_color,repeat_enable,filter_linear_mipmap;
uniform bool sacred=false;
uniform float reveal=.0;
varying vec3 world;
varying flat vec2 chart;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 chart=UV2;
}
void fragment(){
 vec3 sample_colour=chart.x<.5?texture(antler,UV).rgb:(chart.x<1.5?texture(portrait,UV).rgb:(chart.x<2.5?texture(summer,UV).rgb:vec3(1.)));
 vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
 vec3 eye=normalize(CAMERA_POSITION_WORLD-world);
 vec3 light=normalize(vec3(-.52,.78,.52));
 float key=.57+.48*smoothstep(-.63,.91,dot(n,light));
 float rim=pow(1.-clamp(dot(n,eye),.0,1.),3.);
 float wet=1.-step(1.25,abs(chart.y-5.5));
 float glint=pow(max(.0,dot(n,normalize(light+eye))),wet>.5?84.:32.);
 vec3 tint=OUTPUT_IS_SRGB?pow(max(COLOR.rgb,vec3(.001)),vec3(.4545)):COLOR.rgb;
 vec3 base=sample_colour*tint;
 vec3 colour=base*key+vec3(1.,.913,.775)*(.064*rim+(.061+.91*wet)*glint);
 if(sacred){
  float fur=smoothstep(.10,.48,sample_colour.r)*(1.-wet);
  float spots=smoothstep(.42,.91,sample_colour.g);
  vec3 gold=mix(vec3(.97,.476,.081),vec3(1.,.935,.771),spots);
  colour=mix(colour,gold*key,fur*.69);
  colour+=vec3(1.,.787,.29)*fur*(.076+.411*rim+.49*glint);
  colour+=reveal*vec3(1.,.649,.16);
  if(reveal>.0 && fract(sin(dot(floor(world*103.),vec3(21.27,74.39,36.49)))*5843.13)<reveal)discard;
 }
 ALBEDO=colour;
}