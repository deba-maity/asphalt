shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform float silver=0.;
varying vec3 point;
void vertex(){point=VERTEX;}
void fragment(){
	vec3 n=normalize(NORMAL);
	float light=clamp(.45+.6*dot(n,normalize(vec3(.49,.54,.85))),.0,1.);
	float locks=sin(4171.*point.x+33.*sin(20.34*point.y+4.*point.z)+791.*point.z);
	float pepper=fract(sin(dot(floor(point*1870.),vec3(79.293,118.68,45.34)))*1791.613)-.5;
	float edge=pow(1.-clamp(dot(VIEW,n),.0,1.),3.);
	vec3 hair=vec3(.171,.123,.096)+vec3(.173,.138,.105)*light;
	hair+=vec3(.072,.065,.053)*pepper*(.38+.5*light)+vec3(.024,.021,.019)*locks;
	hair+=vec3(.103,.049,.018)*edge;
	float age=1.-smoothstep(.016,.041,abs(point.x));
	hair+=vec3(.092,.084,.069)*(1.-age)*(1.-smoothstep(.00,.04,point.y));
	vec3 deep=hair*vec3(.39,.348,.371);
    vec3 white=mix(hair*vec3(1.31,1.72,2.04),vec3(.848,.808,.762),.38*light+.16*pepper);
    ALBEDO=mix(deep,white,pow(silver,1.74));
}
