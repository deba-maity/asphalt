shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://mithila/space/scenery/sea.gdshaderinc"
#include "res://mithila/space/scenery/harbour_swell.gdshaderinc"

// The five lanes, the supply yards and the work islands share one small
// occupancy map. It is updated only when a span is set down or removed.
uniform sampler2D foundations : filter_linear, repeat_disable;
uniform vec2 map_scale;
uniform float tide = 0.;
varying vec3 sight;
varying vec3 geom;
varying float crest;
varying vec2 location;

void vertex() {
	location=VERTEX.xz;
	vec3 gradient;
	crest=tide_at(location,gradient);
	geom=gradient;
	VERTEX.y+=crest;
	sight=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	vec3 sea=water_surface(location,sight,geom,crest,location);
	sea=cliff_wash(sea,location,sight,crest,location);
	if(abs(location.x)<20.){
		// Shadow shortens as the water rises. The wash is pinned to the
		// pile line and broken into moving lace, rather than a solid border.
		float height=1.248-tide-.615*crest;
		vec2 uv=.5+location*map_scale;
		vec2 lean=vec2(.432,-.649)*map_scale*max(.091,height);
		float wake=texture(foam_map,location*.298+clock*vec2(.034,-.057)).r-.446;
		float front=sin(1.89*location.x+3.81*location.y+27.61*wake+1.131*clock);
		vec2 wash=uv+map_scale*(.326*geom.xz+vec2(.53,.64)*wake+vec2(.079,-.081)*front);
		float contact=texture(foundations,wash).r;
		float cast=texture(foundations,wash-lean).r;
		float shadow=texture(foundations,wash-lean*.471).r;
		float edge=1.-smoothstep(14.,20.,abs(location.x));
		float amount=min(.636,.329*contact+.272*cast+.179*shadow);
		sea*=1.-edge*amount*(1.-smoothstep(29.,68.,length(sight)));
		float seam=smoothstep(.131,.417,abs(contact-shadow));
		float lace=smoothstep(.103,.304,wake+.223*crest+.149*front);
		sea=mix(sea,vec3(.69,.866,.91),.284*seam*lace*edge*(1.-evening*.63));
	}
	ALBEDO=sea;
}
