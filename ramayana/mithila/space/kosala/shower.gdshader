shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

uniform float age=0.;
uniform float strength=.5;
uniform float light=0.;
uniform vec3 origin=vec3(0.);
varying float opacity;
void vertex(){
	vec4 drop=INSTANCE_CUSTOM;
	float fall=age*(9.47+3.8*drop.z);
	vec3 centre=vec3(drop.x*24.-12.+fall*.172,drop.y*11.-fall,drop.w*24.-12.+fall*.043);
	centre=mod(centre-origin,vec3(24.,11.,24.));
	centre+=origin-vec3(12.,0.,12.);
	float dist=length(centre-CAMERA_POSITION_WORLD);
	float size=mix(.096,.242,drop.y)*(.94+dist*.031);
	vec3 path=vec3(-.172,1.,-.043)*size;
	vec3 right=INV_VIEW_MATRIX[0].xyz*(.007+min(10.,dist)*.0016);
	VERTEX=centre+right*VERTEX.x+path*VERTEX.y;
	opacity=(.27+.46*drop.z)*strength*smoothstep(.26,1.23,dist)*(1.-smoothstep(8.,12.,dist));
	opacity*=smoothstep(.0,.26,centre.y+.06);
}
void fragment(){
	ALBEDO=vec3(.62,.744,.86)+light*.39;
	ALPHA=opacity*(1.-abs(2.*UV.x-1.))*smoothstep(.0,.23,UV.y)*(1.-smoothstep(.39,1.,UV.y));
}