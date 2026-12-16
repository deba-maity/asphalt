// Six WebGL cameras at each actor mark, filtered in linear light. Each
// octahedral tile has a four-pixel folded gutter for the edge of the map.
uniform sampler2D surroundings : source_color,filter_linear,repeat_disable;
uniform vec2 tile_origin = vec2(.75,.50);

vec3 nearby_light(vec3 direction) {
	vec2 uv=direction.xz/(abs(direction.y)+abs(direction.x)+abs(direction.z));
	if (direction.y<0.) {
		uv=(1.-abs(uv.yx))*(step(vec2(0.),uv)*2.-1.);
	}
	uv=.5+uv*(124./256.);
	return texture(surroundings,tile_origin+uv*vec2(.25,.50)).rgb;
}
