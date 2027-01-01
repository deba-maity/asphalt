shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// The same brocade used for the handover is seen here across a room.
// Sample the loose embroidery across its pixel footprint so the gold
// does not flicker above the lamp as the camera moves past the doorway.
uniform sampler2D brocade : source_color, filter_linear, repeat_disable;
uniform float chosen = 1.;
uniform float dusk = 0.;
varying vec3 exposure;
varying float distance_to_eye;

void vertex(){
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 n = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	distance_to_eye=distance(p,CAMERA_POSITION_WORLD);
	float light=.493+.31*dot(n,normalize(vec3(-.38,.461,.672)));
	float wick=1.-smoothstep(.07,.74,length(vec2((UV.x-.5)*.684,1.-UV.y)));
	exposure = mix(vec3(.673,.621,.547),vec3(.18,.187,.211),dusk)*light;
	exposure += vec3(.347,.193,.071)*wick;
}

void fragment(){
	vec2 uv = vec2((chosen+mix(.029,.971,UV.x))/3.,mix(.017,.983,UV.y));
	vec2 step_px=min(vec2(.012),.217*fwidth(uv));
	vec2 dx=vec2(step_px.x,step_px.y);
	vec2 dy=vec2(step_px.x,-step_px.y);
	vec3 stitch = texture(brocade,uv+dx).rgb+texture(brocade,uv-dx).rgb;
	stitch += texture(brocade,uv+dy).rgb+texture(brocade,uv-dy).rgb;
	vec3 cloth = mix(stitch*.25,vec3(.415,.147,.081),.59*smoothstep(6.,23.,distance_to_eye));
	ALBEDO = cloth*exposure;
}
