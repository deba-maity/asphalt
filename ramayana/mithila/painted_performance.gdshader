shader_type canvas_item;
render_mode unshaded;

uniform sampler2D chart : filter_nearest, repeat_disable;
uniform sampler2D next_paint : source_color, filter_linear_mipmap, repeat_disable;
uniform ivec2 grid;
uniform int span = 0;
uniform int columns = 1;
uniform bool from_atlas = false;
uniform vec4 sheet_a;
uniform vec4 sheet_b;
uniform vec4 whole_a;
uniform vec4 whole_b;
uniform vec4 domain;
uniform vec4 rect_a;
uniform vec4 rect_b;
uniform float fraction;
uniform float opacity = 1.0;
uniform float breath;
uniform sampler2D face_book : source_color, filter_linear_mipmap, repeat_disable;
uniform bool face_enabled = false;
uniform vec4 face_a;
uniform vec4 face_b;
uniform vec4 tile_a;
uniform vec4 tile_b;
uniform vec2 expression_amount;
uniform vec2 neck;
uniform float gaze;
varying vec2 ink_a;
varying vec2 ink_b;

// Each pair of channels retains a full sixteen-bit texture coordinate.
vec2 unpack_uv(vec4 bytes) {
	vec4 u=round(bytes*255.0);
	return vec2(u.r*256.0+u.g,u.b*256.0+u.a)/65535.0;
}

void vertex() {
	ivec2 cell=ivec2(round(UV*vec2(grid-ivec2(1))));
	cell+=ivec2((span%columns)*2*grid.x,(span/columns)*grid.y);
	ink_a=unpack_uv(texelFetch(chart,cell,0));
	ink_b=unpack_uv(texelFetch(chart,cell+ivec2(grid.x,0),0));
	vec2 a=rect_a.xy+ink_a*rect_a.zw;
	vec2 b=rect_b.xy+ink_b*rect_b.zw;
	float arc=4.0*fraction*(1.0-fraction);
	vec2 midway=domain.xy+UV*domain.zw;
	vec2 at=mix(a,b,fraction)+(midway-.5*(a+b))*arc;
	at.y+=breath*smoothstep(28.0,300.0,-at.y);
	if (face_enabled) {
		float angle=gaze*(1.0-smoothstep(neck.y-9.0,neck.y+9.0,at.y));
		vec2 p=at-neck;
		at=neck+vec2(p.x*cos(angle)-p.y*sin(angle),p.x*sin(angle)+p.y*cos(angle));
	}
	VERTEX=at;
}

vec4 face_paint(vec4 base,vec2 ink,vec4 region,vec4 tile) {
	vec2 uv=(ink-region.xy)/region.zw;
	if (all(greaterThanEqual(uv,vec2(0.0))) && all(lessThanEqual(uv,vec2(1.0)))) {
		vec4 detail=texture(face_book,tile.xy+uv*tile.zw);
		float weight=detail.a*(uv.y<.52 ? expression_amount.x : expression_amount.y);
		base.rgb=mix(base.rgb,detail.rgb,weight);
		base.a=max(base.a,weight);
	}
	return base;
}
void fragment() {
	float mix_ink=smoothstep(.20,.80,fraction);
	vec4 a=texture(TEXTURE,from_atlas ? sheet_a.xy+ink_a*sheet_a.zw : ink_a);
	vec4 b=texture(next_paint,from_atlas ? sheet_b.xy+ink_b*sheet_b.zw : ink_b);
	if (face_enabled && max(expression_amount.x,expression_amount.y)>.004) {
		a=face_paint(a,(rect_a.xy+ink_a*rect_a.zw-whole_a.xy)/whole_a.zw,face_a,tile_a);
		b=face_paint(b,(rect_b.xy+ink_b*rect_b.zw-whole_b.xy)/whole_b.zw,face_b,tile_b);
	}
	float cover=mix(a.a,b.a,mix_ink);
	vec3 paint=mix(a.rgb*a.a,b.rgb*b.a,mix_ink)/max(cover,.00001);
	COLOR=vec4(paint,cover*opacity);
}
