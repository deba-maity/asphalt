shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform sampler2D earth : source_color, filter_linear_mipmap, repeat_enable;
uniform float dusk = .0;
varying vec2 field;
varying float depth;

void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	field=p.xz;
	depth=distance(p,CAMERA_POSITION_WORLD);
}

void fragment(){
	float grain=texture(earth,field*.914).g;
	float wash=texture(earth,field*.317+grain*.151).r;
	float pulse=.929+.041*sin(TIME*4.37+field.x)+.037*cos(TIME*6.43+field.y);
	float s=UV.x+.46*(grain-.423)+.536*(wash-.611);
	float core=1.-smoothstep(.079,.439,s);
	float coal=1.-smoothstep(.311,.71,s);
	float glow=1.-smoothstep(.14,1.,UV.x);
	vec3 burnt=mix(vec3(.16,.104,.083),vec3(.091,.063,.072),dusk)*(.526+1.31*grain);
	vec3 light=vec3(1.,.354,.071)*(.73+pulse*.194);
	ALBEDO=mix(burnt,light,core*.867)+light*glow*(.261+.27*dusk);
	ALPHA=clamp(.53*coal+.331*glow+.143*core,.0,.879)*(1.-smoothstep(31.,61.,depth));
}
