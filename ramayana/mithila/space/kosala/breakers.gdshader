shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled;
uniform sampler2D swell : filter_linear_mipmap, repeat_enable;
uniform float clock=0.;
uniform float dusk=0.;
varying vec2 around;
varying vec3 world_pos;

void vertex(){
	// The local positive X axis points downstream. Extend just the
	// lee side of the surface to let the two trains of foam separate.
	around=VERTEX.xz;
	around.x+=.91;
	VERTEX.x=around.x;
	world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float swell_y=.64*sin(world_pos.z*.991+world_pos.x*.583+clock*1.542)+.32*sin(world_pos.z*.539-world_pos.x*.44+clock*.732);
	float crest=1.-smoothstep(.0,.63,abs(length(around)-.86));
	VERTEX.y+=swell_y*.022+crest*(.067+.029*sin(world_pos.x*8.6+clock*5.38));
}

void fragment(){
	vec2 p=around;
	vec2 offset=vec2(clock*.51,.0);
	vec3 turbulent=texture(swell,(p-offset)*.45+world_pos.xz*.019).xyz-.5;
	vec3 bubbles=texture(swell,(p-offset*1.48+turbulent.xy*.21)*1.24).xyz-.5;
	float side=abs(p.y+.189*turbulent.x+.097*bubbles.y);
	float broken=length(vec2(p.x*.923,side))+.63*turbulent.z+.22*bubbles.y;
	float bow=(1.-smoothstep(.06,.47,abs(broken-.84)))*(1.-smoothstep(.02,.68,p.x));
	float wake=side-(.89+.106*p.x+.121*sin(p.x*5.64-clock*1.37));
	float stem=(1.-smoothstep(.0,.48,abs(wake)))*smoothstep(-.39,.34,p.x)*(1.-smoothstep(.41,3.17,p.x));
	float scatter=clamp(.51+2.78*turbulent.z+2.21*bubbles.z,.0,1.);
	float wash=.33*(1.-smoothstep(.0,1.32,side))*smoothstep(.0,.69,p.x)*(1.-smoothstep(.77,3.16,p.x));
	float front=max(bow,stem);
	// The bow stays white enough to be a warning at rowing distance. At
	// the far bank the same turbulent current breaks into smaller streaks.
	float crest=sin(22.*wake+3.7*turbulent.z+5.1*bubbles.x+clock*2.51);
	float trail=smoothstep(.21,.91,crest+.81*turbulent.z)*.42*stem;
	float white=smoothstep(.08,1.,front+wash+.63*turbulent.y+.31*bubbles.z+.21*trail);
	vec3 shade=mix(vec3(.146,.453,.416),vec3(.868,.963,.913),white);
	float far_bank=smoothstep(19.,51.,length(world_pos-CAMERA_POSITION_WORLD));
	shade=mix(shade,vec3(.45,.619,.62),.286*far_bank);
	ALBEDO=shade*(1.-.51*dusk);
	ALPHA=clamp((front+wash)*(.32+.71*scatter)+.28*trail,0.,.936);
}
