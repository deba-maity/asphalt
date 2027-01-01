shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://mithila/space/scenery/sea.gdshaderinc"
#include "res://mithila/space/scenery/harbour_swell.gdshaderinc"

// Centre of the moving shoulder, single or paired, summit height.
uniform vec4 flight_rock = vec4(.0);
varying vec3 at;
varying vec3 sight;
varying vec3 geom;
varying float crest;
varying vec2 uv_run;

void vertex(){
	uv_run=VERTEX.xz-vec2(0.,distance_run);
	vec3 gradient;
	crest=tide_at(uv_run,gradient);
	geom=gradient;
	VERTEX.y+=crest;
	at=VERTEX;
	sight=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
	vec3 result=water_surface(at.xz,sight,geom,crest,uv_run);
	vec2 delta=at.xz-flight_rock.xy;
	if(flight_rock.w>.0 && abs(delta.y)<16.){
		if(flight_rock.z<.0){
			delta.x-=sign(delta.x)*12.6;
			delta/=vec2(.851,.837);
		}
		// Project both shelves and their lee shadows into the moving
		// swells. Camera and player share the same unchanged tide_at().
		float apron=length(delta*vec2(.641,.948))-5.631;
		vec2 shade_delta=delta-vec2(.43,-.77)*flight_rock.w*.451;
		float shadow=1.-smoothstep(3.31,6.93,length(shade_delta*vec2(.639,1.08)));
		float fold=texture(foam_map,uv_run*.126+clock*vec2(.021,-.087)).g-.437;
		float swash=texture(foam_map,uv_run.yx*.296+vec2(fold,.073*clock)).r-.633;
		float draw=apron+1.434*fold+2.117*swash-.873*crest;
		float lace=1.-smoothstep(.047,.413,abs(draw-.694));
		float foam=1.-smoothstep(-.394,1.447,draw);
		vec3 shelf=mix(vec3(.037,.56,.513),vec3(.062,.217,.247),evening);
		vec3 shore=mix(result,shelf,.437*(1.-smoothstep(-.82,3.31,draw)));
		shore*=1.-.397*shadow;
		float white=.241+.691*smoothstep(-.094,.147,swash+fold+.092*crest);
		vec3 breaker=mix(vec3(.816,.913,.92),vec3(.413,.482,.551),evening);
		shore=mix(shore,breaker,white*(.487*lace+.491*foam));
		result=mix(result,shore,1.-smoothstep(43.,73.,length(sight)));
	}
	ALBEDO=cliff_wash(result,at.xz,sight,crest,uv_run);
}
