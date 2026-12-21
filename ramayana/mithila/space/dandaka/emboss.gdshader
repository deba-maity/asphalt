shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// Distinct finishes for crests, brass scales and oiled harness. The repeat
// is anchored to the vertex in the actor's space, including on a moving cart.
uniform sampler2D patina : source_color, repeat_enable, filter_linear_mipmap;
uniform float dusk=0.0;
varying vec3 grain_pos;
varying vec3 key;
varying vec3 gleam;

void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 v=normalize(CAMERA_POSITION_WORLD-p);
	if(dot(n,v)<0.) n=-n;
	grain_pos=VERTEX;
	vec3 sun=normalize(vec3(-.36,.73,.56));
	float light=smoothstep(-.49,.89,dot(n,sun));
	float edge=pow(1.-clamp(dot(n,v),0.,1.),3.);
	float shine=pow(max(0.,dot(n,normalize(v+sun))),48.);
	vec3 midday=mix(vec3(.32,.316,.37),vec3(1.23,1.17,1.01),light);
	vec3 evening=mix(vec3(.23,.24,.37),vec3(.94,.72,.54),light);
	key=COLOR.rgb*mix(midday,evening,dusk);
	gleam=vec3(1.,.82,.51)*(.37*shine+.13*edge*light);
}

void fragment(){
	vec2 uv=vec2(grain_pos.x+grain_pos.z*.627,grain_pos.y+grain_pos.z*.67);
	float metal=texture(patina,uv*2.37).g;
	float fleck=texture(patina,uv.yx*7.31).r;
	ALBEDO=key*(.7+.62*metal+.32*fleck)+gleam*(.58+metal);
}
