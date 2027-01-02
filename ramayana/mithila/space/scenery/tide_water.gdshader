shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://mithila/space/scenery/sea.gdshaderinc"

uniform sampler2D ripple : filter_linear_mipmap, repeat_enable;
varying vec3 at;
varying vec3 sight;
varying vec3 geom;
varying float crest;

void vertex(){
	// Concentrate the existing grid rows at the swash while preserving
	// the same 148 m horizon and water animation as the crossing.
	VERTEX.z*=.147+.853*abs(VERTEX.z)/74.;
	vec3 gradient;
	crest=tide_at(VERTEX.xz,gradient);
	float shallow=1.-smoothstep(-4.117,1.237,VERTEX.z);
	float outer=smoothstep(7.,11.,abs(VERTEX.x));
	float power=mix(.603*shallow,.516,outer);
	VERTEX.y=crest*power+.036*(1.-power);
	geom=mix(vec3(0.,1.,0.),gradient,power);
	at=VERTEX;
	sight=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
	vec2 p=at.xz;
	vec2 flow=vec2(.041,-.053)*clock;
	vec2 open=texture(ripple,p*vec2(.142,.269)+flow).rg-.5;
	vec2 broken_wave=texture(ripple,p*.641+open*.189-.76*flow).gr-.5;
	float metres=length(sight);
	vec2 slant=(open*.916+broken_wave*.614)*(1.-smoothstep(13.,43.,metres));
	vec3 n=normalize(geom+vec3(slant.x,0.,slant.y));
	vec3 water=water_surface(p,sight,n,crest,p);
	float noise=texture(foam_map,p*.263+.037*clock+slant*.129).g;
	float wash=.11*sin(p.x*1.719+clock*1.411)+.17*crest+.299*(noise-.461);
	float hollow=smoothstep(1.331,3.484,abs(p.x))*(.347+.231*sin(p.x*1.279)+.133*cos(p.x*2.119));
	float offshore=1.21-hollow-p.y+wash+slant.y*.349;
	float reef=abs(p.x+6.692+.316*sin(p.y*.771));
	float stones=smoothstep(-36.,-33.,p.y)*(1.-smoothstep(-3.,-1.,p.y));
	// The shore is finite. Beyond the headland retain open water,
	// even when the reverse angle looks back across the beach.
	float beach=(1.-smoothstep(1.7,4.8,-offshore))*(1.-smoothstep(6.,10.,abs(p.x)));
	float shallows=(1.-smoothstep(.19,2.441,offshore))*beach;
	shallows=max(shallows,stones*(1.-smoothstep(1.58,3.447,reef)));
	vec3 sand=mix(vec3(.364,.668,.513),vec3(.381,.52,.574),evening);
	water=mix(water,sand,shallows*(.396+.372*noise));
	// Breaking foam turns around the western groyne and the stone flight.
	vec2 edge=p-vec2(8.644,-2.837);
	float stop=length(edge+slant);
	float broken=.843*stones*(1.-smoothstep(.043,1.386,abs(reef-1.39+wash+slant.y)));
	broken=max(broken,.628*(1.-smoothstep(.821,3.126,stop)));
	float drift=texture(foam_map,p*.634+vec2(.107,.059)*clock+slant*.26).g;
	float sparkle=smoothstep(.311,.612,drift*.671+noise*.541+.216*slant.y+.112*crest);
	float line=1.-smoothstep(.021,.657,abs(offshore+wash*.683));
	line=max(line,.51*(1.-smoothstep(.016,.211,abs(offshore-.736-.317*crest+.189*slant.x))));
	float lace=max(broken,line)*(.126+.697*sparkle);
	vec3 froth_tint=mix(vec3(.921,.981,.918),vec3(.776,.763,.841),evening);
	water=mix(water,froth_tint,clamp(lace*max(beach,broken),0.,.82));
	float shade_rocks=stones*(1.-smoothstep(.41,1.859,reef))*smoothstep(-.19,.187,crest);
	water*=1.-.314*shade_rocks;
	float moon=pow(max(.0,dot(n,normalize(normalize(sight)+vec3(-.67,.57,-.68)))),163.);
	float glitter=abs(dot(slant,vec2(.63,.74)));
	float west=1.-smoothstep(.1,.95,abs(p.x+7.093+slant.x*.743));
	float east=1.-smoothstep(.21,1.16,abs(edge.x+.611*slant.x));
	float glint=west*stones+east*(1.-smoothstep(1.39,4.31,abs(edge.y)));
	vec3 strip=vec3(.914,.561,.256)*glint*smoothstep(.124,.446,glitter);
	water=mix(water,water*.689+strip,.571*glint);
	water+=vec3(1.,.892,.743)*moon*.546;
	ALBEDO=water;
}
