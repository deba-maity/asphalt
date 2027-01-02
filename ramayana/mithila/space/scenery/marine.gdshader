shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

// The high sea stage uses a cool key from the water, a warmer glow
// from the western sky and salt staining up to the high-water line.
// Local coordinates keep the grain attached to moving flight strips.
uniform sampler2D mineral : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D soil : source_color, filter_linear_mipmap, repeat_enable;
uniform float evening=.0;
uniform bool overflight=false;
varying vec3 local;
varying vec3 world;
varying vec3 eye;
varying vec3 normal;
varying vec3 blend;
varying flat int layer;

void vertex(){
	layer=int(floor(COLOR.a*(255./16.)));
	local=VERTEX;
	local.y*=length(MODEL_MATRIX[1].xyz);
	if(layer==8){
		float breeze=sin(dot(local.xz,vec2(.728,.441))+TIME*1.38);
		VERTEX.x+=breeze*.049;
	}
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	eye=CAMERA_POSITION_WORLD-world;
	blend=NORMAL*NORMAL;
}

void fragment(){
	vec3 n=normalize(normal);
	vec3 v=normalize(eye);
	vec3 light=normalize(vec3(-.514,.472,.732));
	vec3 ink=COLOR.rgb;
	float wet=1.-smoothstep(.22,1.44,world.y-184.);
	float details=.0;
	if(layer==8){
		ink*=.74+.451*abs(dot(n,light));
	}else{
		vec3 p=local*vec3(.344,.513,.344);
		vec2 cut=vec2(.636*p.x-.584*p.z,p.y+.132*p.x+.081*p.z);
		float dust=texture(soil,p.xz*.386+.47*cut).g;
		float stone=texture(mineral,.819*p.xz).g*blend.y
			+texture(mineral,p.yz*.846).g*blend.x+texture(mineral,p.xy*.846).g*blend.z;
		float flakes=texture(grain,cut*vec2(.849,.534)+dust*.376).g;
		float seam=sin(p.y*7.824+p.x*.842+p.z*.516+stone*6.219+flakes*4.32);
		float fracture=1.-smoothstep(.133,.321,flakes+.18*seam-.08*dust);
		float value=clamp((dust-.416)*1.968+(stone-.379)*1.37+(flakes-.385)*.963,-.49,.471);
		details=value;
		if(layer==7){
			// Soft sod on the working ledge, broken by islands of dry clay.
			float dirt=texture(soil,local.xz*.661+.11*stone).r;
			float roots=texture(grain,local.xz*.517-.08*flakes).g;
			float broken=smoothstep(.44,.81,dirt+.621*roots+.091*seam-.231);
			float radius=length(local.xz);
			float meadow=smoothstep(.483,1.607,radius+.228*seam+.657*(dirt-.541));
			ink*=mix(vec3(.771,.941,.721),vec3(1.129,.989,.918),broken);
			ink=mix(ink,vec3(.276,.359,.158),.794*meadow);
			ink*=.889+value*.611+.457*(roots-.387);
		} else {
			float moss=smoothstep(.379,.863,n.y+value*.276+.301*seam);
			ink*=1.084+.749*value+.088*seam-.226*fracture;
			ink=mix(ink,ink*vec3(.686,1.078,.578),moss);
			ink*=1.-.36*wet;
		}
	}
	float sun=smoothstep(-.217,.943,dot(light,n)+.447*details);
	vec3 blue=mix(vec3(.661,.794,.906),vec3(.467,.536,.737),evening);
	vec3 gold=mix(vec3(1.227,1.176,1.036),vec3(.939,.846,.877),evening);
	vec3 lit=ink*mix(blue,gold,sun);
	lit=mix(lit,vec3(dot(lit,vec3(.264,.562,.174))),.187*evening);
	float glint=pow(max(.0,dot(n,normalize(v+light))),27.);
	lit+=glint*(.391*wet+.021)*vec3(.66,.851,1.);
	float haze=smoothstep(7.,76.,length(eye));
	float mist=smoothstep(4.,31.,length(eye))*(1.-smoothstep(.31,4.27,world.y-184.));
	vec3 air=mix(vec3(.619,.767,.781),vec3(.304,.306,.461),evening);
	vec3 horizon=mix(vec3(.694,.799,.786),vec3(.362,.259,.402),evening);
	// At flight height we look down onto the outer reefs. Carry the
	// contrast of the palms and rocks all the way through the far strip.
	float density=overflight?.401:.607;
	vec3 near=mix(lit,air,min(.74,density*haze+.12*mist));
	float veil=overflight?.227*smoothstep(61.,114.,length(eye)):smoothstep(67.,95.,length(eye));
	ALBEDO=mix(near,horizon,veil);
}
