shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://mithila/space/scenery/sea.gdshaderinc"

// The deck and the suspended tile share the same surface. Project grain
// locally so the crane can turn without sliding texture over a load.
uniform sampler2D stone : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D timber : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D weave : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D mineral : source_color, filter_linear_mipmap, repeat_enable;
uniform float sea_level = 184.;
uniform float tide = 0.;
varying flat int surface_id;
varying vec3 local;
varying vec3 face;
varying vec3 normal_at;
varying vec3 sight;
varying vec3 position;
varying float waterline;

void vertex() {
	surface_id=int(floor(COLOR.a*(255./16.)));
	local=VERTEX;
	if(surface_id==7){
		// A narrow gold border traces the free edge of the signal.
		float t=UV.x*UV.x;
		float wave=clock*3.81+dot(MODEL_MATRIX[3].xz,vec2(.78,.57))+7.761*UV.x;
		VERTEX.z+=t*(.139*sin(wave)+.043*sin(wave*2.116));
		VERTEX.y+=t*.043*sin(wave*.831);
	} else if(surface_id==8){
		float t=UV.y*UV.y;
		VERTEX.z+=t*.079*sin(7.131*UV.x+clock*2.011);
	}
	position=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	sight=CAMERA_POSITION_WORLD-position;
	face=abs(NORMAL);
	normal_at=MODEL_NORMAL_MATRIX*NORMAL;
	vec3 gradient;
	waterline=position.y-sea_level-tide-.615*tide_at(position.xz,gradient);
}

void fragment() {
	vec3 look=normalize(sight);
	vec3 n=normalize(normal_at);
	if(dot(n,look)<0.)n=-n;
	vec2 plane=face.y>.685?local.xz:(face.z>face.x?local.xy:local.zy);
	vec3 base=COLOR.rgb;
	float sun=mix(.84,.42,evening);
	vec3 light=normalize(vec3(-.46,sun,.723));
	float direct=smoothstep(-.61,.91,dot(n,light));
	float rough=texture(stone,plane*.563).g-.48;
	float vein=texture(mineral,plane*vec2(.823,.624)).r-.47;
	float grain=texture(timber,plane*vec2(.668,.293)).g-.391;
	if(surface_id==0){
		// Mineral bands in the sawn sides and granular wear on the top.
		float strata=local.y*8.67+grain*.48+vein*.393;
		float seams=abs(fract(strata)-.5);
		float edge=1.-smoothstep(.008,.039+fwidth(strata),seams);
		float cut=edge*(1.-smoothstep(.113,.504,fwidth(strata)))*(1.-face.y);
		float flecks=smoothstep(.131,.312,vein+.376*rough);
		base*=.953+.706*rough+.738*vein-.139*cut;
		base=mix(base,vec3(.832,.801,.692),flecks*.291);
	} else if(surface_id==2 || surface_id==4){
		float bark=texture(timber,plane*vec2(2.483,.257)).r-.47;
		float gash=smoothstep(.119,.318,bark-.288*grain);
		base*=.861+.866*grain+.694*bark;
		base+=gash*(surface_id==2?vec3(.116,.081,.023):vec3(.117,.138,.062));
	} else if(surface_id==3){
		base*=.923+.571*vein+.372*grain;
	} else if(surface_id==5){
		float turns=(plane.x-plane.y)*31.41;
		float twist=sin(turns*6.28318)*(1.-smoothstep(.163,.731,fwidth(turns)));
		base*=.913+.149*twist+.483*rough;
	} else if(surface_id==6){
		base*=1.+.517*vein;
	} else if(surface_id==7 || surface_id==8 || surface_id==9){
		float thread=texture(weave,UV).r;
		vec2 seam=min(UV,1.-UV);
		float hem=min(seam.x*2.71,seam.y);
		float border=1.-smoothstep(.027,.049+fwidth(hem),abs(hem-.075));
		base*=.701+.497*thread;
		base=mix(base,vec3(.942,.714,.339),border*.84);
	}
	vec3 daylight=mix(vec3(.465,.533,.636),vec3(1.247,1.147,1.018),direct);
	vec3 dusk=mix(vec3(.311,.362,.491),vec3(.923,.734,.591),direct);
	vec3 lit=base*mix(daylight,dusk,evening);
	vec3 half_ray=normalize(look+light);
	float caustic=pow(max(0.,dot(n,half_ray)),25.);
	float edge=pow(max(0.,1.-abs(dot(n,look))),3.);
	if(surface_id==6){
		lit+=vec3(1.,.774,.441)*(.424*caustic+.141*edge+.119*direct);
	} else if(surface_id==7){
		lit+=base*.226;
	}
	// The tide advances and retreats across each support. A dark wet band
	// stays above the surf for the full swell and picks up moving highlights.
	float lip=waterline+.173*vein;
	float wet=(1.-smoothstep(.027,.576,lip))*(1.-smoothstep(.79,1.232,position.y-sea_level));
	vec3 reflected=mix(vec3(.267,.616,.636),vec3(.332,.376,.478),evening);
	lit*=1.-.369*wet;
	lit+=reflected*wet*(.199*edge+.17*caustic+.063);
	float lace=texture(foam_map,position.xz*.18+clock*vec2(.009,-.036)).r;
	lit+=reflected*(1.-smoothstep(.0,.09,abs(lip)))*smoothstep(.274,.616,lace)*.37;
	float depth=length(sight);
	vec3 haze=mix(vec3(.702,.803,.793),vec3(.41,.297,.427),evening);
	ALBEDO=mix(lit,haze,.751*smoothstep(19.,74.,depth));
}
