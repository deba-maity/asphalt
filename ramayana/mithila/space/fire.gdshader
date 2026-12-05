shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D flame : source_color,filter_linear_mipmap,repeat_disable;
uniform float phase=0.0;
void vertex(){
	float h=1.0-UV.y;
	VERTEX.x+=h*h*(.022*sin(TIME*5.7+phase)+.011*sin(TIME*10.0+phase));
	VERTEX.y+=h*.027*sin(TIME*6.3+phase);
}
void fragment(){
	vec4 c=texture(flame,UV);ALBEDO=c.rgb*1.20;ALPHA=c.a;
}
