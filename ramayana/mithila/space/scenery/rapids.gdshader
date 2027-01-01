shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform sampler2D swell : filter_linear_mipmap, repeat_enable;
uniform float age=0.;
uniform float sunset=0.;
uniform vec3 rescue=vec3(0.);
varying vec3 crest;
varying vec3 world;
varying vec2 flow_uv;

void vertex() {
	// U follows the bend of the crossing itself. Flood water heaps up
	// against the upstream face and breaks around each post to the east.
	bool rocks=COLOR.a>.5;
	float width=rocks?1.694:1.186;
	float speed=rocks?2.53:2.067;
	float x=UV.x;
	float z=UV.y;
	float along=abs(fract((5.42-z)/1.55+.5)-.5)*1.55;
	float face=abs(x+width);
	float lee=x-width;
	float breaker=1.-smoothstep(.0,1.,face);
	float reach=1.-smoothstep(.0,4.91,lee);
	float channel=smoothstep(-.014,.577,lee)*reach;
	float phase=age*speed-x*1.23+sin(z*3.64-age*.94);
	float run=.5+.5*sin(3.81*phase+z);
	float post=1.-smoothstep(.0,.37,along);
	float roll=breaker*(rocks?.891:.571+.46*post);
	float tail=channel*(.59+.43*post);
	float height=roll*(.036+.076*run)+tail*(.012+.041*run);
	float bank=1.-smoothstep(4.317,5.07,abs(z));
	VERTEX.y+=height*bank+.009*cos(age*3.67+2.74*z);
	crest=vec3(roll,tail,bank);
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	flow_uv=vec2(world.x-speed*age,z);
}

void fragment() {
	vec3 fine=texture(swell,flow_uv*vec2(.16,.416)).rgb-.5;
	vec3 curl=texture(swell,(flow_uv+vec2(.271*age,-.079*age))*vec2(.442,.981)+fine.xy*.137).rgb-.5;
	float striation=.5+.5*sin(15.67*flow_uv.y+1.27*flow_uv.x+.45*sin(age*1.69)+2.41*fine.x+2.13*curl.y);
	float reach=abs(UV.x);
	float wide=1.-smoothstep(6.1,9.17,reach);
	float strands=smoothstep(.572,.942,striation)*smoothstep(-.04,.27,curl.x+fine.y)*wide;
	float pressure=crest.x*(.773+.341*striation)+crest.y*(.51+.453*striation);
	float spill=length(world.xz-rescue.xy);
	pressure+=rescue.z*(1.-smoothstep(.031,1.573,spill+.42*fine.g));
	float chops=2.68*curl.b+2.73*fine.b+.361*fine.g+.33*curl.r;
	float hot=smoothstep(.159,1.067,pressure+chops+.24*strands);
	vec3 deep=vec3(.109,.326,.339);
	vec3 mist=vec3(.827,.951,.89);
	float distant=smoothstep(18.,61.,length(CAMERA_POSITION_WORLD-world));
	ALBEDO=mix(mix(deep,mist,hot)*(1.-.491*sunset),vec3(.491,.641,.666),.381*distant);
	ALPHA=crest.z*clamp(.541*strands+.818*pressure*(.532+.649*hot),.0,.944);
}
