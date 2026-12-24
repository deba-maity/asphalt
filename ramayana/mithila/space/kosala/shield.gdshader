shader_type spatial;
render_mode unshaded, shadows_disabled;

// Weathered hide, a rolled brass binding and stitched sun on both faces.
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap;
uniform bool binding = false;
varying vec3 pos;
varying vec3 norm;
varying vec3 eye;

void vertex(){
	pos = VERTEX;
	norm = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	eye = CAMERA_POSITION_WORLD - (MODEL_MATRIX*vec4(pos,1.)).xyz;
}

void fragment(){
	vec2 p = pos.xz/.491;
	float r = length(p);
	float a = atan(p.y,p.x+.00001);
	float wear = texture(grain,p*.819).r;
	float streak = texture(grain,p*vec2(1.171,3.317)).g;
	float grain_light = .74+.45*wear+.43*streak;
	vec3 hide = mix(vec3(.23,.089,.066),vec3(.462,.197,.103),.61+.34*cos(5.4*r));
	vec3 metal = vec3(.841,.57,.231);
	float blur = clamp(fwidth(r)*.667,.002,.063);
	float stroke = min(abs(r-.827),abs(r-.733));
	float stitch = (1.-smoothstep(.009,.016+blur,stroke)) * (.43+.45*smoothstep(-.9,-.55,sin(a*49.)));
	float ray = .42 + .078*cos(a*12.) + .041*cos(a*6.);
	float crest = 1.-smoothstep(.004,.016+blur,min(abs(r-.313),abs(r-ray)));
	float worked = binding?1.:max(stitch,crest*.83);
	vec3 n = normalize(norm);
	vec3 sun = normalize(vec3(-.64,.87,.37));
	float key = .57+.62*smoothstep(-.57,.77,dot(n,sun));
	float gleam = pow(max(.0,dot(n,normalize(sun+normalize(eye)))),24.);
	ALBEDO = mix(hide,metal,worked)*key*grain_light+vec3(1.,.79,.52)*gleam*(.03+.71*worked);
}
