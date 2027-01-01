shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, world_vertex_coords;

// Bent pale grass at the winter landing. Keep droplets attached to
// the blades so the white glints follow the light as each stem sways.
uniform float dusk = .0;
varying vec3 straw;
varying float silver;
varying float glint;
varying float frost;

void vertex() {
	vec3 p = VERTEX;
	vec3 eye = normalize(CAMERA_POSITION_WORLD-p);
	float wind = dot(p.xz,vec2(.811,.564));
	float bend = sin(1.627*TIME+wind)+.368*sin(2.514*TIME+.813*p.z);
	float reach = smoothstep(.031,1.,p.y);
	VERTEX.xz += vec2(.073,.019)*reach*bend;
	VERTEX.y -= reach*bend*bend*.008;
	vec3 n = normalize(NORMAL+vec3(.127,.047,-.079)*bend*reach);
	vec3 sun = normalize(vec3(-.364,.743,.561));
	float scatter = .782+.326*abs(dot(sun,n));
	float awn = smoothstep(.436,.731,COLOR.b);
	float rim = pow(1.-clamp(abs(dot(eye,n)),.0,1.),3.);
	frost = smoothstep(.069,.732,p.y+.341*awn);
	float air = smoothstep(22.,74.,distance(p,CAMERA_POSITION_WORLD));
	vec3 blade = COLOR.rgb*scatter*(.731+.462*reach);
	straw = mix(blade*(1.-.187*awn),vec3(.824,.847,.713),.243*frost);
	straw = mix(straw,vec3(.678,.743,.77),.343*air);
	silver = (.138*rim+.076*awn)*frost;
	float side = abs(dot(normalize(sun+eye),n));
	glint = smoothstep(.754,.96,side)*(.41+.59*frost);
}

void fragment() {
	float seam = smoothstep(.157,.477,abs(UV.x-.5));
	float cap = smoothstep(.767,.977,UV.y);
	float drops = sin(67.73*UV.y+9.322*UV.x);
	float beads = smoothstep(.711,.997,drops)*seam*frost;
	vec3 ice = vec3(.754,.953,1.);
	vec3 tint = straw*(1.-.117*seam)+ice*(silver+.097*beads);
	tint += ice*(cap+.471*beads)*(.07+.412*glint);
	tint *= mix(vec3(1.),vec3(.417,.458,.634),dusk);
	ALBEDO = OUTPUT_IS_SRGB?tint:pow(tint,vec3(2.2));
}
