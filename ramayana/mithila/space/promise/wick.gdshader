shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying vec3 radiance;
void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	float phase=1.5*p.x+4.51*p.z;
	float breeze=sin(TIME*6.8+phase)+.517*sin(TIME*10.931-p.x*.523);
	float height=clamp(VERTEX.y/.28,0.,1.);
	float rise=height*height;
	VERTEX.xz+=rise*vec2(.042*breeze,.019*cos(phase+TIME*4.3));
	VERTEX.y+=rise*(.039*sin(TIME*8.41+phase)+.036*sin(TIME*13.2-p.z));
	vec3 fire=mix(vec3(1.23,1.124,.721),vec3(1.286,.418,.068),rise);
	vec3 oil=mix(vec3(.443,.211,.073),vec3(.984,.615,.213),clamp(NORMAL.y*.5+.5,.0,1.));
	radiance=VERTEX.y<0.||length(VERTEX.xz)>.088?oil:fire;
}
void fragment(){ALBEDO=radiance;}
