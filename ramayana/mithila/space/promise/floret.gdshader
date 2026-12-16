shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying vec3 light;
void vertex(){
	vec3 centre=MODEL_MATRIX[3].xyz;
	vec3 surface=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-surface);
	vec3 fire=vec3(0.,.74,-1.25)-surface;
	float key=dot(n,normalize(vec3(-.37,.77,.414)));
	float edge=1.-clamp(dot(n,eye),.0,1.);
	float dusk=.48+.29*smoothstep(-.42,.81,key)+.135*max(.0,n.y);
	float flicker=sin(TIME*9.163+.3*centre.x)*.09+sin(TIME*3.671)*.065;
	float warmth=(.61+.38*max(.0,dot(n,normalize(fire))))*(1.5+flicker)/(1.+dot(fire,fire));
	float fold=.53+.52*UV.x+.132*UV.y;
	vec3 dye=COLOR.rgb*mix(vec3(1.,.651,.46),vec3(1.08,.995,.886),UV.x);
	vec3 through=vec3(.235,.102,.019)*(edge*edge)*UV.x;
	light=(dye*fold*(vec3(.98,.892,.897)*dusk+vec3(1.25,.66,.23)*warmth))+through;
}
void fragment(){ALBEDO=light;}