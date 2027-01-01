shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, world_vertex_coords;
#include "res://mithila/space/scenery/sea.gdshaderinc"

// Each strip descends into the same swell as the main surface. Vertex
// colour stores the crest profile or a shared launch phase for a drop.
uniform bool whirlpool=false;
uniform float force=1.;
varying vec3 place;
varying vec3 eye;
varying vec3 slope;
varying float surface;
varying float lather;
varying float spray;

void vertex(){
	vec3 p=VERTEX-vec3(.0,184.,.0);
	vec2 local=p.xz-MODEL_MATRIX[3].xz;
	float wave=sin(UV.x*2.741+clock*2.784+UV.y*1.5);
	float surge=cos(UV.x*5.964-clock*3.171+1.943*wave);
	float h=p.y*(.971+.423*wave+.197*surge);
	if(COLOR.b>.5){
		float rise=fract(clock*1.32+COLOR.g);
		h=p.y+.092+rise*(1.-rise)*(1.614+2.029*COLOR.g);
		p.xz+=local*(rise*.387-.127);
	}else if(COLOR.a<.5){
		p.xz+=vec2(.127*wave,.216*surge);
	}else{
		p.xz+=local*(.056*wave+.047*surge);
	}
	vec3 gradient;
	surface=tide_at(p.xz-vec2(.0,distance_run),gradient);
	slope=gradient;
	p.y=surface+h*force-.197*(1.-force);
	place=p;
	VERTEX=p+vec3(.0,184.,.0);
	eye=CAMERA_POSITION_WORLD-VERTEX;
	lather=COLOR.r;
	spray=COLOR.b;
}

void fragment(){
	vec2 flow=place.xz-vec2(.0,distance_run);
	vec3 sea=water_surface(place.xz,eye,slope,surface,flow);
	float roll=sin(UV.x*7.736+UV.y*3.14-clock*2.417);
	float grain=texture(foam_map,flow*.861+vec2(clock*.153,-clock*.176)).g;
	float foam=smoothstep(.34,1.103,lather+.26*roll+2.86*(grain-.431));
	vec3 top=mix(vec3(.89,.988,1.),vec3(.611,.674,.844),evening);
	vec3 lift=whirlpool ? vec3(.334,.101,.232) : vec3(.026,.538,.593);
	vec3 lace=mix(lift,top,.937*foam);
	float rise=smoothstep(.02,whirlpool ? .151 : .297,place.y-surface);
	float strength=length(shade.xy-place.xz);
	// Preserve the moving shadow through the spray while the player
	// steers the shadow over the drawn target.
	float visible=mix(.241,.953,smoothstep(.24,1.746,strength));
	vec3 cap=mix(sea,lace,rise*visible);
	vec3 air=mix(vec3(.694,.799,.786),vec3(.362,.259,.402),evening);
	ALBEDO=mix(mix(cap,top,spray*(.251+.347*grain)),air,smoothstep(29.,66.,length(eye)));
}
