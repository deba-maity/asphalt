shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

#include "res://mithila/space/promise/ford_shadow.gdshaderinc"
uniform sampler2D stone : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D ground : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cover_map : filter_linear_mipmap, repeat_disable;
uniform float stream_height = -.18;
uniform bool channel = true;
uniform float sunset = 0.;
varying vec3 world;
varying vec3 norm;

void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	norm=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	projected=project_shadow(world);
}

void fragment(){
	vec3 n=normalize(norm);
	vec3 light=normalize(vec3(-.364,.743,.561));
	vec3 eye=normalize(CAMERA_POSITION_WORLD-world);
	float ao=texture(cover_map,world.xz/192.+.5).r;
	vec2 xz=world.xz+world.y*vec2(.583,-.715);
	vec3 rock=texture(stone,.87*xz).rgb;
	vec3 patina=texture(ground,vec2(.35*xz.x-.39*xz.y,1.3*world.y+.16*xz.x+.21*xz.y)).rgb;
	float height=channel?(abs(world.z+7.)<15.?stream_height:-.18):-.4;
	float rise=world.y-height;
	float damp=1.-smoothstep(.038,.256,rise+.292*(patina.r-.63));
	float dapple=patina.g-.434;
	float moss=smoothstep(.342,.541,patina.g+rock.b-.436)*(.39+.54*max(.0,n.y));
	vec3 fine=texture(ground,xz*vec2(1.483,2.073)+.42*world.y).rgb;
	float strata=patina.r-.63+1.36*(fine.g-.44);
	float layers=world.y*5.2-dot(world.xz,vec2(.578,.41))+6.25*dapple+1.22*strata;
	float marks=1.-smoothstep(.005,.067,abs(fract(layers)-.5));
	marks*=1.-smoothstep(.064,.276,fwidth(layers));
	vec3 clay=rock*(.806+1.36*dapple+1.01*strata-.127*marks);
	clay=mix(clay,vec3(.275,.293,.116)*(1.+1.55*dapple),moss);
	clay*=mix(vec3(1.),vec3(.461,.518,.551),damp);
	float shine=pow(max(.0,dot(normalize(light+eye),n)),14.);
	float rim=pow(1.-clamp(dot(eye,n),0.,1.),3.);
	vec3 daylight=mix(vec3(.54,.65,.78),vec3(1.15,1.13,1.07),smoothstep(-.462,.924,dot(light,n)));
	// Each fissure keeps its own occlusion and iron oxide tint. The
	// broken surfaces pick up warm light on the upper exposed ledges.
	float grain=dot(rock,vec3(.21,.68,.11));
	float upper=smoothstep(.041,.626,rise);
	float cut=COLOR.b;
	float crevice=COLOR.g;
	vec3 quartz=mix(vec3(1.094,.894,.692),vec3(.784,.777,.801),smoothstep(.354,.659,grain));
	vec3 seam=mix(quartz,vec3(.539,.392,.327),.63*cut);
	clay*=mix(vec3(1.),seam,.89*upper);
	clay*=.76+.23*crevice+.21*(fine.g-.47);
	clay*=1.-.233*cut;
	float body=.61+.57*smoothstep(-.057,.594,world.y);
	float self=clamp((crevice-.7)*.85+.79,.35,1.);
	vec3 colour=clay*daylight*self*body*mix(.76,1.14,COLOR.r);
	colour+=vec3(.613,.817,.821)*(.077+.29*damp)*(shine+.5*rim);
	colour*=mix(vec3(1.),vec3(.653,.716,.858),ao);
	colour*=mix(vec3(1.),vec3(.67,.627,.74),sunset);
	ALBEDO=mix(colour*crossing_light(),mix(vec3(.56,.653,.684),vec3(.218,.23,.363),sunset),.563*smoothstep(17.,81.,distance(CAMERA_POSITION_WORLD,world)));
}
