// The medicine clearing uses this height for flowers and contact shadows.
// Keep in step with alpine.gd::meadow_height and highmeadow.py::elevation.
float relief(vec2 uv){
	float fall=.0064*uv.x*uv.x+.0047*uv.y*uv.y;
	float angle=.118*sin(dot(uv,vec2(.575,.873)))+.078*cos(dot(uv,vec2(.777,-.491)));
	float h=3.716+.771*cos(uv.x*.247)*cos(uv.y*.208)+angle-fall;
	if(winter)h-=.214*clamp(-uv.y*.174+.217*uv.x,-.523,1.);
	return h;
}
