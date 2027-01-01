shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

// Shallow wheel impressions in the dust, between the gate and the
// charge line. UV.x measures distance across the raised edges.
uniform sampler2D earth : source_color, filter_linear_mipmap, repeat_enable;
uniform float dusk = .0;
varying vec2 p;
varying float light;
varying float cover;

void vertex() {
	p=VERTEX.xz;
	vec3 n=normalize(NORMAL);
	light=clamp(.86+.73*dot(n,vec3(-.423,-.081,.39)),.38,1.19);
	float depth=distance(CAMERA_POSITION_WORLD,(MODEL_MATRIX*vec4(VERTEX,1.)).xyz);
	cover=COLOR.a*(1.-smoothstep(23.,41.,depth));
}

void fragment() {
	vec2 grit=texture(earth,p*vec2(.783,.596)).gr;
	float s=abs(UV.x+.136*(grit.x-.5));
	float width=clamp(fwidth(UV.x),.027,.32);
	float lip=1.-smoothstep(.019,.257+width,abs(s-.523));
	float rim=1.-smoothstep(.581,.922,s);
	float packed=.67+.321*sin(p.y*4.191+grit.x*9.73);
	float breaks=sin(p.y*1.979+p.x*1.26+grit.y*3.71)+.611*cos(7.132*p.y+grit.x*11.92);
	float weathered=.161+.839*smoothstep(-.614,.74,breaks);
	vec3 brown=mix(vec3(.209,.111,.087),vec3(.714,.497,.317),lip);
	vec3 shade=mix(vec3(1.),vec3(.503,.412,.427),dusk);
	ALBEDO=brown*shade*light;
	ALPHA=cover*rim*(.214+.21*packed+.147*grit.y)*weathered;
}
