shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float lift=.0;
uniform float strength=1.;
uniform float beating=.0;
uniform bool ripple=false;
uniform float age=.0;
void fragment(){
	vec2 p=(UV-.5)*2.;
	float f=abs(p.x);
	if(ripple){
		float r=length(p);
		float edge=.748+.016*sin(p.y*28.+age*3.11)+.033*sin(p.x*35.+p.y*25.);
		float pulse=sin(r*44.-age*4.2+p.y*.43);
		float foam=smoothstep(.51,.88,pulse)*smoothstep(.27,.63,r)*(1.-smoothstep(edge,.997,r));
		ALBEDO=vec3(.731,.867,.784);
		ALPHA=foam*.341;
	}else{
		float span=.827-.176*beating;
		float trace=p.y+.094-.127*cos(f*5.)-.173*f;
		float d=length(vec2(p.x*1.97,p.y*.65))-.173;
		float wing=max(abs(trace)-(.176-.118*f),f-span);
		float tail=length(vec2(p.x*1.36,p.y+.283))-.121;
		float field=min(min(wing,d),tail);
		float blur=.038+.131*lift;
		ALBEDO=vec3(.041,.047,.036);
		ALPHA=strength*(1.-smoothstep(-blur,blur,field))*(.293-.127*lift);
	}
}
