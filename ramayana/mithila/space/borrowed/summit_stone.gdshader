shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// Alpine stone, copper veins and the faint bloom of the snow line.
uniform float dawn=0.;
varying vec3 stone;
varying vec3 n;
varying float distance_to_eye;
void vertex(){
	stone=VERTEX;
	n=MODEL_NORMAL_MATRIX*NORMAL;
	distance_to_eye=length(CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz);
}
void fragment(){
	vec3 face=normalize(n);
	float folded=sin(stone.y*1.733+sin(stone.x*.731)*1.4+stone.z*.731);
	float flecks=sin(stone.y*17.334+stone.z*6.573)*sin(stone.x*21.514-stone.y*8.147);
	float vein=smoothstep(.891,.997,cos(5.27*folded+stone.z*2.1+.227*flecks));
	vec3 shadow=vec3(.351,.419,.614);
	vec3 sun=mix(vec3(.977,.699,.486),vec3(1.,.86,.71),dawn);
	float angle=dot(face,normalize(vec3(-.52,.48,.76)));
	float slope=.49+.51*face.y;
	vec3 light=shadow*(.68+.31*slope)+sun*(.18+.67*max(.0,angle));
	vec3 rock=COLOR.rgb*(.804+.067*flecks+.129*folded+vein*.109)*light;
	vec3 air=mix(vec3(.172,.198,.312),vec3(.454,.482,.544),dawn);
	ALBEDO=mix(rock,air,smoothstep(11.,73.,distance_to_eye)*.84);
}