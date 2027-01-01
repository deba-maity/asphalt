shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

// Each wake follows its own wheel. Fade the sheet between the tyre
// contact and the highest point of the puff, then let it settle.
uniform sampler2D particles : source_color, filter_linear_mipmap, repeat_enable;
uniform float dusk = 0.;
varying vec2 offset;
varying float opacity;

void vertex(){
	float age=INSTANCE_CUSTOM.x;
	offset=INSTANCE_CUSTOM.yz;
	opacity=(1.-smoothstep(.19,.991,age))*smoothstep(.016,.14,age);
	mat4 billboard=mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	MODELVIEW_MATRIX=VIEW_MATRIX*billboard;
	VERTEX.xy*=.267+1.13*age;
}

void fragment(){
	float grain=texture(particles,UV*.72+offset).g;
	float fog=1.-smoothstep(.079,.373+.133*grain,length(UV-.5));
	ALBEDO=mix(vec3(.832,.661,.458),vec3(.397,.374,.387),dusk);
	ALPHA=fog*opacity*(.114+.349*grain);
}
