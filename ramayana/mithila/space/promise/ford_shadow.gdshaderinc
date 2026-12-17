// The bridge and stones sit above the terrain. Reuse the actor shadow
// already rendered into the ground light map for this frame.
uniform sampler2D silhouette_map : filter_linear, repeat_disable, hint_default_black;
uniform bool use_silhouette = false;
uniform mat4 light_view;
uniform float shadow_width = 10.;
varying vec2 projected;
vec2 project_shadow(vec3 w) {
	vec3 plane=(light_view*vec4(w,1.)).xyz;
	return vec2(plane.x,-plane.y)/shadow_width+vec2(.5);
}
vec3 crossing_light() {
	if(!use_silhouette||any(greaterThan(abs(projected-.5),vec2(.495))))return vec3(1.);
	vec2 d=1./vec2(textureSize(silhouette_map,0));
	float field=.4*texture(silhouette_map,projected).r;
	field+=.15*texture(silhouette_map,projected+d).r;
	field+=.15*texture(silhouette_map,projected-d).r;
	field+=.15*texture(silhouette_map,projected+d*vec2(-1.,1.)).r;
	field+=.15*texture(silhouette_map,projected+d*vec2(1.,-1.)).r;
	return mix(vec3(1.),vec3(.454,.503,.57),field);
}
