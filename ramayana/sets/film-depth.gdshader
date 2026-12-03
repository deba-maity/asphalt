shader_type canvas_item;
render_mode unshaded;
uniform sampler2D distance_plate : filter_linear,repeat_disable;
uniform vec2 quadrant = vec2(0.0);
uniform vec2 camera_travel = vec2(0.0);
uniform float focus = 0.48;
uniform float lamp = 0.0;
uniform float seconds = 0.0;
void fragment(){
	vec2 lo=quadrant*.5+TEXTURE_PIXEL_SIZE*2.0;
	vec2 hi=quadrant*.5+vec2(.5)-TEXTURE_PIXEL_SIZE*2.0;
	float depth=texture(distance_plate,UV).r;
	vec2 eye=clamp(UV+(depth-focus)*camera_travel,lo,hi);
	vec4 plate=texture(TEXTURE,eye);
	// The fire alters the warm surfaces closest to it. Skin and the whole sky stay steady.
	float warmth=smoothstep(.13,.37,plate.r-plate.b)*smoothstep(.30,.79,depth);
	plate.rgb*=1.0+lamp*warmth*(.016*sin(seconds*7.8)+.008*sin(seconds*13.4));
	COLOR=plate;
}