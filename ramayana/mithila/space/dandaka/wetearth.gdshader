shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

uniform sampler2D earth : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D soil : source_color, filter_linear_mipmap, repeat_enable;
uniform bool print_only=false;
varying vec2 dirt_uv;
varying vec4 pigment;

void vertex(){
	dirt_uv=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	pigment=COLOR;
}

void fragment(){
	vec2 p=dirt_uv;
	vec3 broad=texture(earth,p*.516).rgb;
	vec3 fine=texture(earth,p*1.913+broad.rb*.123).rgb;
	vec3 floor_tone=texture(soil,p*.793).rgb;
	vec3 grit=texture(soil,p*4.71).rgb;
	float grains=fine.g*.55+grit.r*.45;
	float silt=dot(floor_tone,vec3(.37,.41,.22));
	vec2 cross_uv=UV*2.-1.;
	float ragged=.351*sin(p.x*16.+broad.g*3.76)+.225*cos(p.y*21.+silt*2.86)+.424*sin(p.x*4.27+p.y*6.981);
	float wet=clamp(.92-silt*.66+.21*ragged,.0,1.);
	vec3 colour;
	float alpha;
	if(print_only){
		colour=pigment.rgb*(.562+.841*grains+.237*silt);
		float sparkle=smoothstep(.54,.701,grit.r)*wet;
		colour+=vec3(.059,.073,.071)*sparkle;
		alpha=clamp(pigment.a*(.847+.28*grains),.0,1.);
	}else{
		float bank=length(cross_uv+vec2(.012*cos(p.y*12.671),.04*sin(p.x*6.17)));
		float broken=bank+.169*ragged+.191*(grains-.39)+.28*(silt-.318);
		float stain=1.-smoothstep(.578,1.034,broken);
		vec3 loam=vec3(.317,.247,.164)*(.37+.63*grains+.716*silt);
		vec3 green=floor_tone*vec3(.721,.701,.56);
		colour=mix(loam,green,.22*(1.-wet))+.146*broad;
		colour*=vec3(1.,1.03,1.09)-wet*vec3(.091,.054,.019);
		alpha=stain*(.323+.538*wet)*(1.-smoothstep(.772,1.,bank));
	}
	ALBEDO=OUTPUT_IS_SRGB?colour:pow(max(colour,vec3(.001)),vec3(2.2));
	ALPHA=alpha;
}
