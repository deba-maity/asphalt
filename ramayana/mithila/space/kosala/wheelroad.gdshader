shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform sampler2D roughness_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D soil : source_color, repeat_enable, filter_linear_mipmap;
uniform float scorched = 0.0;
varying vec3 point;

void vertex() {
	point = VERTEX;
}

// A wheel leaves a broken trough and a light-catching bank. The track
// follows the cart's arc while the width responds to soft pockets of soil.
float track(float x,float width,float aa) {
	float channel=1.-smoothstep(.043,.12+aa,abs(x)/width);
	float bank=1.-smoothstep(.014,.063+aa,abs(x-.144*width));
	return (.074*bank-.144*channel)*(1.-smoothstep(.037,.163,aa));
}

void fragment() {
	vec2 p=point.xz;
	vec2 across=vec2(.771*p.x-.637*p.y,.637*p.x+.771*p.y);
	float wind=texture(roughness_map,p*.024).g-.5;
	float earth=texture(soil,p*vec2(.16,.19)).g-.44;
	vec3 fine=texture(soil,across*.933).rgb;
	float chips=texture(soil,p*1.96+wind*.026).r-.63;
	float dust=texture(soil,across*.046).r-.63;
	float crust=texture(soil,p*.403+earth*.28).g-.44;
	float ground_noise=clamp(1.41*earth+.95*crust+1.3*chips+.95*(fine.r-.63),-.437,.412);
	float track_x=p.x+.42*sin(.078*p.y)+.26*cos(.181*p.y)+.48*earth+.117*crust;
	float edge=abs(p.x+.731*sin(p.y*.15)+wind*2.411)+dust*5.36+ground_noise*.98;
	float path=1.-smoothstep(4.17,9.46,edge);
	float bank=smoothstep(4.52,7.67,edge);
	float grit=smoothstep(.036,.184,abs(crust)+.51*abs(chips));
	float shoulder=smoothstep(.23,.83,bank*.937+.287*grit+earth*.95);
	float aa=max(.002,fwidth(track_x));
	float rut=track(abs(track_x)-1.061,1.187+ground_noise,aa);
	float other=track(abs(track_x+.483*sin(p.y*.128)) - 3.792,.87+earth,aa);
	float wear=(rut+.57*other)*smoothstep(-.052,.061,dust+.439*earth+.37*wind-.018);
	vec3 verge=mix(vec3(.219,.243,.1),vec3(.259,.168,.121),scorched);
	vec3 clay=mix(vec3(.363,.239,.154),vec3(.652,.497,.317),clamp(.547+dust*2.91+.617*wind,.0,1.));
	vec3 base=mix(verge,clay,path);
	base=mix(base,vec3(.339,.251,.128),shoulder*.37);
	float crown=1.-smoothstep(.32,.97,abs(.65*sin(.931*p.y+.417*p.x)+wind+earth));
	float cover=smoothstep(2.46,10.631,edge+2.28*sin(.48*p.y))*crown;
	float dapple=cover*smoothstep(-.183,.171,earth+.25*crust+wind+.07);
	float shade=1.-.299*dapple-.115*bank-.084*smoothstep(6.6,13.2,edge);
	float grain=.64+.31*shoulder+.157*grit;
	base*=shade*(1.065+grain*ground_noise+wear);
	base+=vec3(.37,.249,.137)*max(.0,ground_noise-.19)*grit;
	float haze=smoothstep(39.,118.,length((INV_VIEW_MATRIX[3].xyz - (MODEL_MATRIX*vec4(point,1.)).xyz).xz));
	ALBEDO=mix(base,vec3(.49,.486,.391),haze*.631);
}
