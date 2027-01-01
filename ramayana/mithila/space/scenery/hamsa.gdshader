shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled;

uniform sampler2D noise_map : source_color,filter_linear_mipmap,repeat_enable;
uniform float sunset = .0;
varying vec3 local;
varying vec3 ray;
varying vec3 n;
varying flat int kind;

void vertex(){
	local=VERTEX;
	kind=int(floor(COLOR.a*(255./16.)));
	n=MODEL_NORMAL_MATRIX*NORMAL;
	ray=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
	vec3 eye=normalize(ray);
	vec3 lamp=normalize(vec3(-.364,.743,.561));
	vec3 sky=mix(vec3(.553,.754,.823),vec3(.991,.674,.422),sunset);
	vec3 shade=vec3(.061,.281,.267);
	vec3 colour;
	if(kind==12){
		// Flow follows the spout's curved centreline. The projected
		// sun remains fixed as one walks from one pond to the next.
		float flow=texture(noise_map,UV*vec2(1.8,2.12)-vec2(.0,1.371)*TIME).r;
		vec3 normal=normalize(n);
		float rim=pow(1.-abs(dot(eye,normal)),1.81);
		float glint=pow(max(.0,dot(normal,normalize(eye+lamp))),17.);
		colour=mix(vec3(.157,.402,.434),sky,clamp(.218+flow+rim,.0,1.));
		colour+=vec3(.55,.497,.35)*glint;
	}else{
		vec2 p=local.xz;
		vec2 drift=texture(noise_map,p*.514+vec2(.044,.033)*TIME).rg;
		drift-=texture(noise_map,p.yx*.771+vec2(.071,-.029)*TIME).gb;
		// Water enters directly below the end of the little parabolic jet.
		vec2 offset=p-vec2(.0,1.552)+.097*drift;
		float radius=length(offset);
		float phase=29.4*radius-TIME*8.12+8.56*drift.y;
		float wake=sin(phase+2.191*sin(.529*phase+TIME*.633));
		float spread=1.-smoothstep(.093,1.19,radius);
		float ring=wake*spread*(1.-smoothstep(.021,.114,fwidth(radius)));
		vec2 gradient=.267*drift+.084*ring*offset/max(.01,radius);
		vec3 normal=normalize(vec3(gradient.x,1.,gradient.y));
		vec3 reflection=reflect(-eye,normal);
		float glint=pow(max(.0,dot(reflection,lamp)),64.);
		float glaze=pow(1.-clamp(dot(normal,eye),.0,1.),2.46);
		vec2 edge=vec2(.943,3.736)-abs(p);
		float depth=smoothstep(-.12,.489,min(edge.x,edge.y));
		vec2 tile=floor(p*4.);
		float cut=abs(sin(tile.x*.997+tile.y*4.117));
		vec3 floor_colour=shade*(.38+.61*depth)*(.913+.119*cut+.341*drift.x+.13*ring);
		float arcade=.5+.5*sin((p.y+drift.x*1.96)*3.09+reflection.z*14.18);
		float roof=smoothstep(.234,.631,reflection.y+.236*arcade);
		vec3 reflected=mix(vec3(.037,.18,.157),sky,roof);
		colour=mix(floor_colour,reflected,.19+.431*glaze);
		colour+=vec3(1.,.812,.544)*glint*.67+vec3(.091,.158,.173)*max(.0,ring);
		float plume=1.-smoothstep(.066,.189,radius+.039*wake);
		colour=mix(colour,sky,plume*(.881+.117*sin(17.58*TIME)));
	}
	ALBEDO=colour*mix(vec3(1.),vec3(.768,.742,.871),sunset*.57);
}
