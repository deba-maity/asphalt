shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D silk : source_color, filter_linear_mipmap, repeat_enable;
uniform float sunset = .0;
varying vec3 pose;

void vertex(){
	float u=UV.x;
	float heave=sin(TIME*2.73-5.764*u+.391*UV.y);
	float flutter=sin(TIME*5.849-11.324*u-.577*UV.y);
	// The two ties are fixed. Wind reaches the free end after the mast.
	VERTEX.z+=u*(.196*heave+.073*flutter);
	VERTEX.y+=u*(.107*heave-.061*flutter);
	VERTEX.x+=u*(.066-.021*heave*heave);
	pose=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
	vec3 n=normalize(cross(dFdx(pose),dFdy(pose)));
	vec3 v=normalize(CAMERA_POSITION_WORLD-pose);
	vec3 sun=normalize(vec3(-.364,.743,.561));
	float diffuse=abs(dot(n,sun));
	float fringe=pow(max(.0,1.-abs(dot(v,n))),2.);
	vec3 tex=texture(silk,UV*vec2(2.1,.83)).rgb;
	float grain=dot(tex,vec3(.837,.196,.11));
	vec3 pigment=COLOR.rgb*(.714+.428*grain);
	vec2 p=(UV-vec2(.213,.5))*vec2(2.618,1.);
	float angle=atan(p.y,p.x+.0001);
	float ring=length(p);
	float flower=1.-smoothstep(.196,.214+fwidth(ring),ring+.053*cos(8.*angle));
	float centre=smoothstep(.051,.067,ring);
	pigment=mix(pigment,vec3(.951,.681,.317),flower*centre*.874);
	vec3 glow=vec3(1.,.771,.416)*(.096*fringe+.121*diffuse*diffuse);
	ALBEDO=(pigment*(.617+.616*diffuse)+glow)*mix(vec3(1.),vec3(.718,.649,.823),sunset);
}
