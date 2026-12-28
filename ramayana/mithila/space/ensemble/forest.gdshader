shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform highp sampler2D design : filter_nearest, repeat_disable;
uniform sampler2D painting : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool painted=false;
uniform vec3 pigment;
uniform int first=0;
uniform int layer=3;
uniform mat3 skull=mat3(1.0);
varying vec3 coat;
vec3 sample_fit(int index){
 return texelFetch(design,ivec2(index & 255,index >> 8),0).rgb;
}
void vertex(){
 int base=first+3*VERTEX_ID;
 VERTEX+=skull*(sample_fit(base)/1024.);
 NORMAL=normalize(NORMAL+skull*sample_fit(base+1));
 vec3 pigment_linear=sample_fit(base+2)*pigment;
 coat=OUTPUT_IS_SRGB?pow(max(pigment_linear,vec3(.0)),vec3(.454545)):pigment_linear;
}
void fragment(){
 vec3 surface=coat;
 if(painted)surface*=texture(painting,UV).rgb;
 ALBEDO=surface;
 float eye=step(5.5,float(layer));
 ROUGHNESS=mix(.84,.245,eye);
 SPECULAR=mix(.27,.61,eye);
 EMISSION=surface*(layer==8?vec3(.76):vec3(.206,.176,.158));
}
