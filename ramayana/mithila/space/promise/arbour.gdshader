shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D crown : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 rivers[3];
uniform float evening=0.;
uniform bool islet=false;
varying vec3 world;
varying vec3 memory;
varying float weight;
varying vec2 quadrant;

void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float turn=round(INSTANCE_CUSTOM.x*4.);
	quadrant=vec2(mod(turn,2.),floor(turn*.5));
	float d=length(CAMERA_POSITION_WORLD-world);
	memory=INSTANCE_CUSTOM.yzw;
	weight=(1.-smoothstep(25.,49.,d))*(1.-.61*evening);
}

void fragment(){
	vec2 p=world.xz;
	vec2 q=UV-.5;
	float wind=sin(dot(vec2(.442,.731),p)+.903*TIME);
	float flutter=sin(dot(vec2(1.049,-1.378),p)+1.697*TIME);
	vec2 shift=vec2(.0075*wind+.0039*flutter,.0036*wind+.0042*flutter);
	vec2 sample_at=(quadrant+clamp(UV+shift,vec2(.018),vec2(.982)))*.5;
	vec2 channels=texture(crown,sample_at).rg;
	float value=mix(channels.g,channels.r,memory.x);
	float low=1.-smoothstep(.012,.234,dot(q,q));
	float edge=1.-smoothstep(.438,.492,max(abs(q.x),abs(q.y)));
	float density=mix(edge*value,low,memory.z)*memory.y*weight;
	for(int i=0;i<3;i++){
		density*=smoothstep(-.09,.21,max(rivers[i].x-p.y,p.y-rivers[i].y));
	}
	if(islet)density*=smoothstep(-.12,.12,p.x+4.88-.48*sin(p.y*.29)-.18*cos(p.y*.74))*(1.-smoothstep(6.15,6.35,p.x));
	// This transparent, depth-tested decal is drawn after the lens.
	// In long-lens daylight views the distant ground receives the
	// canopy fill, with only the broadest contact left in the decal.
	float portrait=smoothstep(5.06,5.83,abs(PROJECTION_MATRIX[1][1]));
	float distance_z=dot(CAMERA_POSITION_WORLD-world,INV_VIEW_MATRIX[2].xyz);
	float beyond=smoothstep(2.42,3.5,distance_z);
	float daylight=.924*portrait*(1.-smoothstep(.047,.265,evening));
	// The longer portrait and the hand-offering angle look through
	// the foreground garland to those garden beds at twilight.
	float ceremony=smoothstep(.764,.874,evening)*smoothstep(3.53,3.79,abs(PROJECTION_MATRIX[1][1]));
	density*=1.-max(daylight,.946*ceremony)*beyond;
	ALBEDO=vec3(1.)-density*vec3(.648,.503,.306);
	ALPHA=1.;
}
