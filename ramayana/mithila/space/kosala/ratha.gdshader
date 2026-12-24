shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D timber : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D silk : source_color, filter_linear_mipmap, repeat_enable;
uniform int section=0; // travelling deck, canopy, wheel
uniform float dusk=0.;
uniform vec2 breeze=vec2(0.);
uniform bool covered=true;
uniform float broken=0.;
uniform vec2 riders[4];
varying vec3 norm;
varying vec3 eye;
varying vec3 local;
varying flat float finish;

void vertex(){
	local=VERTEX;
	finish=floor(COLOR.a*8.+.5);
	if(section==1){
		// Keep the tie, ridge and all four grips still. The metal drops
		// under each scallop move with the hem they are sewn into.
		float span=VERTEX.x/1.455;
		float rise=(VERTEX.z+.253)/1.596;
		float from_top=2.412+.424*(1.-span*span)+.066*rise*rise-VERTEX.y;
		float edge=smoothstep(.97,1.,max(abs(span),abs(rise)));
		float loose=smoothstep(.022,.293,from_top)*edge*smoothstep(1.86,2.18,VERTEX.y);
		float fold=1.-smoothstep(.04,.658,VERTEX.y-.827);
		if(finish==6.||(VERTEX.z<-.964&&abs(VERTEX.x)>1.23))loose+=fold;
		float time=breeze.x;
		float wind=sin(3.861*time+3.671*VERTEX.x+2.14*VERTEX.z)+.41*cos(7.771*time+7.61*VERTEX.z);
		VERTEX.x+=loose*.019*wind;
		VERTEX.z+=loose*(.034*wind-.091*breeze.y);
		VERTEX.y+=loose*.018*breeze.y;
	}
	norm=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	eye=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float thread(float d,float thickness,float filter_width){
	return 1.-smoothstep(thickness-filter_width,thickness+filter_width,abs(d));
}

vec3 brocade(vec2 pos,vec3 cloth,vec3 metal,float blur){
	// Gold sun medallion with a wreath of alternating red and amber
	// petals. The same motif recurs at the centre of each wheel.
	float r=length(pos);
	float a=atan(pos.y,pos.x+.00001);
	float leaf=.5+.5*cos(a*16.);
	float rays=.439+.231*leaf+.072*cos(a*8.);
	float fill=1.-smoothstep(rays-blur,rays+blur,r);
	float gold=thread(r-.356,.036,blur)+thread(r-.785,.018,blur);
	gold+=thread(r-.866,.014,blur)+thread(r-rays,.018,blur);
	vec3 red=mix(vec3(.54,.164,.117),vec3(.75,.34,.164),leaf);
	vec3 c=mix(cloth,red,fill);
	c=mix(c,metal*.93,1.-smoothstep(.238-blur,.238+blur,r));
	return mix(c,metal,clamp(gold,0.,1.));
}

void fragment(){
	vec3 n=normalize(norm);
	vec3 v=normalize(eye);
	vec3 sun=normalize(vec3(-.36,.73,.56));
	float ndl=dot(n,sun);
	float key=smoothstep(-.56,.85,ndl);
	float glint=max(.0,dot(n,normalize(v+sun)));
	float rim=1.-abs(dot(n,v));
	float blur=clamp(.63*length(fwidth(local)),.001,.061);
	vec2 uv=vec2(local.z+.714*local.x,local.y+.21*local.x);
	float grain=texture(timber,uv*vec2(.61,1.47)).g;
	float weave=texture(silk,uv*1.74).r;
	vec3 c=COLOR.rgb;
	vec3 gold=vec3(.976,.697,.292);
	vec3 spec=vec3(1.,.833,.651);
	float gloss=.081;
	float sharpness=24.;
	float sheen=.056;
	float ao=1.;
	if(finish==2.){
		// Dark earth reflection under a turned brass lip and bright sky
		// above it, with narrow highlights from the sun.
		float sky=smoothstep(-.46,.391,reflect(-v,n).y);
		c*=mix(vec3(.648,.514,.476),vec3(1.17,1.21,1.29),sky)*(.846+.26*grain);
		gloss=.711;
		spec=vec3(1.,.784,.439);
		sharpness=52.;
		sheen=.241;
	}else if(finish==4.||finish==8.){
		bool roof=finish==4.;
		vec2 xy=local.xz+vec2(0.,roof?.253:.0);
		vec2 size=roof?vec2(1.455,1.596):vec2(1.214,1.619);
		float edge=min(size.x-abs(xy.x),size.y-abs(xy.y));
		float band=thread(edge-.15,.058,blur);
		float line=thread(edge-.246,.014,blur)+thread(edge-.061,.018,blur);
		float repeat_pos=abs(xy.x)-size.x>abs(xy.y)-size.y?xy.y:xy.x;
		float repeat_d=abs(fract(repeat_pos*5.)-.5)*.145+abs(edge-.15);
		float lattice=thread(repeat_d-.052,.011,blur);
		vec3 border=roof?vec3(.574,.137,.113):vec3(.112,.241,.289);
		c=mix(c,border,band);
		c=mix(c,gold,clamp(line+lattice*band,0.,1.));
		c=brocade(xy*(roof?1.02:1.244),c,gold,blur);
		float stitch=texture(silk,xy*1.62).r;
		c*=.829+.398*stitch;
		if(roof){
			ao=dot(n,v)<.0?.485:1.;
			sheen=.154;
			gloss=.127;
		}
	}else if(finish==5.||finish==6.){
		c*=.746+.438*weave;
		vec2 checks=fract(vec2(uv.x+uv.y,uv.x-uv.y)*6.7)-.5;
		float stitch=thread(length(checks)-.173,.061,blur*6.7);
		c=mix(c,gold,.267*stitch);
		sheen=.157;
	}else if(finish==7.){
		float z=abs(local.x)>1.15?local.z:local.x;
		float line=abs(fract(z/.352)-.5)+abs(local.y-.484)*3.;
		float inlay=thread(line-.392,.026,blur*3.);
		c=mix(c,gold,.453*inlay);
		c*=.67+.621*grain;
		gloss=.143;
	}else{
		c*=.737+.582*grain;
	}
	if(section==0){
		ao=.626+.374*smoothstep(.022,.417,local.y);
		if(finish==8.){
			float contact=0.;
			for(int i=0;i<4;i++){
				vec2 d=(local.xz-riders[i])*vec2(2.417,2.994);
				contact=max(contact,1.-smoothstep(.012,1.,dot(d,d)));
			}
			ao*=1.-contact*.531;
		}
		if(covered){
			float centre=(1.-smoothstep(.817,1.271,abs(local.x)))*(1.-smoothstep(1.137,1.672,abs(local.z)));
			ao*=1.-.334*centre;
		}
	}
	if(broken>.0){
		// Soot and splinters on the abandoned carts, where the riders
		// would otherwise cast their moving shadows across the weave.
		vec2 damage=uv+vec2(.673,.825)*broken;
		float ash=texture(timber,damage*vec2(.428,.282)).r;
		float charcoal=smoothstep(.096,.317,ash*.713+grain*.416);
		vec3 grey=mix(vec3(.142,.108,.091),vec3(.426,.288,.174),charcoal);
		c=mix(c,grey*(.55+.74*grain),clamp(broken*(1.28-.65*charcoal),.0,1.));
		gloss*=.108;
		sheen*=.173;
	}
	vec3 day=mix(vec3(.487,.45,.429),vec3(1.254,1.187,1.104),key)+.061*max(n.y,.0);
	vec3 late=vec3(.439,.408,.53)+key*vec3(.737,.482,.241);
	float shine=gloss*pow(glint,sharpness)+sheen*key*rim*rim;
	ALBEDO=ao*(c*mix(day,late,dusk)+spec*shine*(1.-dusk*.389));
}
