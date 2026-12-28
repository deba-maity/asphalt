// Sculpt in the rest space of the travelling women's portrait. Each set
// of dimensions is in millimetres. Work on the moving vertex, so the lip
// line, teeth and speech channels follow a change of profile together.
// The upper eyelids, earlobes and neck remain on the original bind.
uniform bool fitted_profile=false;
// Nose ridge, tip slope, alar projection and point of the chin.
uniform vec4 bridge_depth=vec4(.0);
// Malar width, lower cheek volume, brow ridge depth and lip roll.
uniform vec4 facial_planes=vec4(.0);
// Chin width, angle of the brow, smile line and cheek height.
uniform vec4 lower_profile=vec4(.0);

float soft_plane(vec2 distance_xy){
	// A smooth compact bell runs out at the boundary of each plane.
	float weight=max(.0,1.-dot(distance_xy,distance_xy));
	return weight*weight;
}

vec3 cast_profile(vec3 p){
	vec3 mm=p*1000.;
	float x=abs(mm.x);
	float y=mm.y;
	float z=mm.z;
	float side=sign(mm.x);
	float front=smoothstep(33.,92.,z);
	float flank=smoothstep(19.,66.,z);
	vec3 d=vec3(.0);
	// The tip raises from the bridge. Restrict the alar base to the
	// sides so the nostrils stay open on a three-quarter view.
	float nose=soft_plane(vec2(x/14.,(y-67.)/22.))*front;
	float tip=soft_plane(vec2(x/15.,(y-51.)/14.))*smoothstep(103.,114.,z);
	float wing=soft_plane(vec2((x-12.)/12.,(y-49.)/12.))*front;
	d.z+=bridge_depth.x*nose+bridge_depth.z*wing;
	d.y+=bridge_depth.y*tip;
	// Pull the chin from below the lower lip and carry its width into
	// the first few centimetres of the lower jaw.
	float chin=soft_plane(vec2(x/34.,(y-.4)/18.))*front;
	float angle=soft_plane(vec2((x-26.)/27.,(y-8.)/19.))*flank;
	d.z+=bridge_depth.w*chin;
	d.x+=side*lower_profile.x*angle*.81;
	float malar=soft_plane(vec2((x-42.)/29.,(y-46.)/23.3))*flank;
	float hollow=soft_plane(vec2((x-47.)/18.,(y-38.)/23.))*flank;
	d.x+=side*facial_planes.x*malar*.59;
	d.y+=lower_profile.w*malar*.51;
	d.z+=facial_planes.y*hollow*.61+.23*facial_planes.x*malar;
	// Leave the entire corneal cap and its eyelids free. The outer
	// arch can rise or fall independently of the inner end.
	float brow=soft_plane(vec2((x-30.)/34.,(y-113.7)/13.56))*front;
	d.y+=lower_profile.y*brow*((x-24.)/17.);
	d.z+=facial_planes.z*brow;
	float roll=soft_plane(vec2(x/32.,(y-25.)/17.5))*smoothstep(91.,106.,z);
	float corner=smoothstep(.0,45.,x)*(1.-smoothstep(33.,52.,x))*soft_plane(vec2(.0,(y-25.)/21.))*front;
	d.z+=facial_planes.w*roll;
	d.y+=lower_profile.z*corner;
	return .001*d;
}
