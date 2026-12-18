shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform float clock=0.;
varying float opacity;

void vertex(){
	float t=clock-INSTANCE_CUSTOM.a;
	vec3 speed=INSTANCE_CUSTOM.xyz;
	float airborne=clamp(speed.y*t-4.905*t*t,.0,1.);
	float age=smoothstep(speed.y*.191,speed.y*.201+.176,t);
	float size=mix(.065,.11,fract(float(INSTANCE_ID)*.617));
	vec3 world=MODEL_MATRIX[3].xyz+vec3(speed.x*t,airborne,speed.z*t);
	world.y+=.021;
	vec3 side=INV_VIEW_MATRIX[0].xyz;
	vec3 up=INV_VIEW_MATRIX[1].xyz;
	vec3 p=world+side*VERTEX.x*size+up*VERTEX.y*size*(.74+speed.y*.54);
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.);
	opacity=.847*(1.-age);
}

void fragment(){
	float size=dot(UV-.5,UV-.5);
	ALBEDO=mix(vec3(.724,.891,.963),vec3(.587,.754,.832),smoothstep(.03,.18,size));
	ALPHA=opacity*(1.-smoothstep(.013,.25,size));
}
