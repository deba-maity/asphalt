shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

uniform sampler2D earth : source_color, filter_linear_mipmap, repeat_enable;
uniform float dusk = 0.;
varying vec2 field;
varying float weight;
varying float core;

void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	field=p.xz;
	weight=COLOR.r*(1.-smoothstep(23.,46.,distance(CAMERA_POSITION_WORLD,p)));
	core=length(VERTEX.xz);
}

void fragment(){
	float pulse=.93+.067*sin(5.34*TIME+field.x)+.036*cos(3.16*TIME+field.y);
	float grain=texture(earth,field*.617).r;
	float burn=1.-smoothstep(.13,.731,core+grain*.214);
	vec3 light=vec3(1.,.533,.216)*(.361+.311*dusk)*pulse*(.511+grain);
	ALBEDO=mix(light,vec3(.121,.056,.036),burn);
	ALPHA=weight*(.187+.267*dusk+.26*burn);
}
