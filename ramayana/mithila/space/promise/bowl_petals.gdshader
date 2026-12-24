shader_type spatial;
render_mode unshaded,shadows_disabled,cull_disabled,depth_draw_never;

uniform bool reflected=false;
uniform vec3 water_level=vec3(0.);
uniform float moment=0.;
uniform float radius=.177;
varying vec3 lit;
varying vec2 plane;
varying float opacity;

mat2 twist(float a){
	float sn=sin(a);
	float cs=cos(a);
	return mat2(vec2(cs,sn),vec2(-sn,cs));
}

void vertex(){
	vec3 point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 root=MODEL_MATRIX[3].xyz;
	vec3 leaf=point-root;
	float seed=INSTANCE_CUSTOM.a;
	float a=seed*28.151+moment*(.779+.46*seed);
	float height=max(.056,root.y-moment*(.718+.284*seed)+.106*sin(a));
	float fall=smoothstep(.056,.369,height);
	mat2 turn=twist((.641+1.177*sin(a*2.427))*fall);
	mat2 spin=twist((.82*sin(a*.712))*fall);
	mat2 yaw=twist(73.9*seed+moment*(.82+seed)*fall);
	leaf.xy=spin*leaf.xy;
	leaf.yz=turn*leaf.yz;
	leaf.xz=yaw*leaf.xz;
	n.xy=spin*n.xy;
	n.yz=turn*n.yz;
	n.xz=yaw*n.xz;
	point=vec3(root.x,height,root.z)+leaf;
	point.xz+=vec2(.25*cos(a),.21*sin(.868*a))+.14*vec2(sin(1.81*a),cos(a*.614));
	float sun=.61+.39*abs(dot(n,vec3(-.34,.76,.55)));
	float petal=length(VERTEX.xz)*24.4;
	lit=INSTANCE_CUSTOM.rgb*sun*mix(vec3(.683,.384,.141),vec3(1.),smoothstep(.04,.921,petal));
	opacity=smoothstep(.0,.62,moment)*(1.-smoothstep(8.56,10.44,moment));
	if(reflected){
		// Reflect the same vertex through the water. Project the ray from
		// the eye to the virtual image onto the surface before clipping it
		// to the vessel. This stays registered as the camera tilts.
		float high=point.y-water_level.y;
		vec3 rel=point-water_level;
		vec3 eye=CAMERA_POSITION_WORLD-water_level;
		float t=eye.y/max(.0001,eye.y+high);
		plane=mix(eye.xz,rel.xz,t);
		plane+=.0017*sin(vec2(34.,58.)*plane.yx+moment*4.7);
		point=water_level+vec3(plane.x,.0017,plane.y);
		opacity*=smoothstep(.0,.083,high)*step(.0,eye.y)*.96;
		lit*=vec3(.91,.945,1.);
		POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(point,1.);
	}else{
		opacity*=smoothstep(.096,.345,length(point-CAMERA_POSITION_WORLD));
		plane=vec2(0.);
		POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(point,1.);
	}
}

void fragment(){
	if(reflected && length(plane)>radius)discard;
	ALBEDO=lit;
	ALPHA=opacity;
}
