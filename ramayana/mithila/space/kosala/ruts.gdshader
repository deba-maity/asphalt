shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;
varying vec2 place;
void vertex(){
	place=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment(){
	vec2 p=floor(place*41.);
	float grain=fract(52.982*fract(dot(p,vec2(.06711,.00584))));
	float side=abs(UV.x-.5)*2.+grain*.087;
	float groove=1.-smoothstep(.32,.65,side);
	float lip=1.-smoothstep(.03,.196,abs(side-.618));
	ALBEDO=mix(vec3(.161,.091,.054),vec3(.685,.501,.312),lip);
	ALPHA=COLOR.a*(.62-.39*grain)*(.81*groove+.47*lip);
}
