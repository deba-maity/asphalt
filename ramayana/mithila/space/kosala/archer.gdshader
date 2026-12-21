shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// Keep the laminate, wrappings, fletchings and painted target on one
// lighting path. The limb morph and changing string length remain live.
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leather : source_color, filter_linear_mipmap, repeat_enable;
uniform int surface_kind=0;
uniform float dusk=.0;
varying vec3 light;
varying float polish;
varying vec3 local_pos;

void vertex(){
	local_pos=VERTEX;
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 sun=normalize(vec3(-.36,.73,.56));
	vec3 eye=normalize(CAMERA_POSITION_WORLD-p);
	float key=smoothstep(-.58,.85,dot(n,sun));
	float rim=pow(1.-clamp(abs(dot(n,eye)),.0,1.),3.);
	float gleam=pow(max(.0,dot(n,normalize(sun+eye))),32.);
	vec3 day=mix(vec3(.48,.41,.39),vec3(1.25,1.18,1.07),key);
	vec3 night=vec3(.38,.42,.54)+key*vec3(.55,.39,.25);
	light=mix(day,night,dusk);
	polish=(.097*rim+.28*gleam)*(1.-.48*dusk);
}

void fragment(){
	vec3 ink=COLOR.rgb;
	float shine=.26;
	if(surface_kind==1){
		ink=texture(grain,UV).rgb;
		// Brass collars immediately below each horn nock.
		float band=1.-smoothstep(.007,.013,abs(UV.y-.904));
		ink=mix(ink,vec3(.886,.551,.194),band);
		shine=.71+1.41*band;
	}else if(surface_kind==2){
		ink=texture(leather,UV).rgb*vec3(.616,.431,.28);
		shine=.49;
	}else if(surface_kind==3){
		ink=vec3(.796,.638,.416);
		shine=.17;
	}else if(surface_kind==4){
		// Each of the thirty dyed coils has its own twist. Filter the
		// narrow fibres as the target recedes from the archer.
		vec2 at=local_pos.xy;
		float r=length(at);
		float phi=atan(at.y,at.x+.00001);
		float nearby=clamp(1.-smoothstep(.011,.029,fwidth(r)),.0,1.);
		vec2 straw_uv=vec2(1.41*phi,r*8.);
		vec3 strand=texture(grain,straw_uv).rgb;
		float ridges=cos(275.576*r+.29*sin(5.*phi))*.087;
		float twist=sin(37.*phi+r*104.)*.046;
		float sheen=.53+.42*dot(strand,vec3(.6,.52,.19));
		ink*=mix(.753,sheen+nearby*(ridges+twist),smoothstep(.001,.007,local_pos.z));
		shine=.11;
	}
	ALBEDO=ink*light+vec3(1.,.844,.607)*polish*shine;
}
