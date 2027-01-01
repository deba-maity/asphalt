shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// The gate, battlements, keep and tent cloth share the district texture
// set. The colour attribute carries pigment, baked shade and a material ID.
uniform sampler2D stone : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D timber : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D carving : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D pierced : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D weave : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 signal = vec3(.62,.179,.159);
uniform vec3 cloth_tint = vec3(1.);
uniform float marks = 0.;
uniform float dusk = 0.;
uniform bool offshore = false;
uniform bool scarred = false;
uniform bool embers = false;
uniform bool reed_mat = false;
uniform bool arrival = false;
varying flat int pigment;
varying vec3 local;
varying vec3 slope;
varying vec3 surface;
varying vec3 sight;
varying float height;
varying flat vec3 canvas_dye;

void vertex(){
	pigment=int(floor(COLOR.a*(255./16.)));
	local=VERTEX;
	// Streamers move from the hem. Their mounting bars stay fixed.
	if(pigment==6){
		float depth=UV.y*UV.y;
		float phase=TIME*1.841+VERTEX.x*.764+VERTEX.y*2.11;
		VERTEX.z+=depth*(.063*sin(phase)+.031*sin(phase*2.13));
	} else if(pigment==7){
		float flare=max(.0,VERTEX.y-1.224);
		float curl=TIME*4.73+MODEL_MATRIX[3].z+7.813*VERTEX.x;
		VERTEX.x+=flare*(.233*sin(curl)+.132*cos(curl*1.816));
		VERTEX.z+=flare*.166*cos(.757*curl);
		VERTEX.y+=flare*.198*sin(1.883*curl);
	}
	// Vary the weaver's dye from one pitched tent to its neighbours.
	float bolt=fract(dot(MODEL_MATRIX[3].xz,vec2(.08213,.21741)));
	canvas_dye=mix(vec3(.848,.481,.379),vec3(1.08,1.042,.942),bolt);
	if(bolt<.27)canvas_dye=vec3(.736,.786,.827);
	surface=NORMAL;
	slope=MODEL_NORMAL_MATRIX*NORMAL;
	vec3 position=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	sight=CAMERA_POSITION_WORLD-position;
	height=offshore?local.y:position.y;
}

// Soft, alternating joints at a scale set in local metres. As the wall
// recedes, fade joints before their apparent width becomes subpixel.
vec3 masonry(vec2 plane,float grain) {
	vec2 st=plane*vec2(1.024,2.252);
	st.x+=mod(floor(st.y),2.)*.5;
	vec2 cell=floor(st);
	vec2 p=fract(st+.069*grain);
	vec2 spacing=max(.004+fwidth(plane)*vec2(1.024,2.252),vec2(.001));
	vec2 fade=1.-smoothstep(vec2(.081),vec2(.318),spacing);
	vec2 mortar=(1.-smoothstep(vec2(.009),.022+spacing,min(p,1.-p)))*fade;
	vec2 bevel=(1.-smoothstep(vec2(.006),.014+spacing,abs(p-vec2(.05,.913))))*fade;
	float id=fract(dot(cell,vec2(.73147,.11287)));
	return mix(vec3(.881,.927,.965),vec3(1.118,1.032,.972),id)
		*(1.-.246*(mortar.x+mortar.y)+.118*(bevel.x+bevel.y));
}

void fragment(){
	vec3 eye=normalize(sight);
	vec3 n=normalize(slope);
	if(dot(n,eye)<.0)n=-n;
	// Choose a projection in the same space as the measured positions.
	// A facade turned across the street must retain its horizontal grain.
	vec2 plane=abs(surface.y)>.684?local.xz:(abs(surface.z)>abs(surface.x)?local.xy:local.zy);
	float mineral=texture(stone,plane*.49).g-.498;
	vec3 colour=COLOR.rgb;
	float rough=.944+1.18*mineral;
	if(pigment==0){
		vec2 scar=plane*vec2(.096,.082)+mineral*.131;
		float stain=texture(timber,scar).g-.38;
		float base=1.-smoothstep(.19,2.27,height+.941*stain);
		colour*=masonry(plane,mineral)*rough*(.968+stain*.59);
		colour=mix(colour,colour*vec3(.522,.726,.411),base*smoothstep(-.231,.197,stain));
	} else if(pigment==1){
		colour*=texture(carving,UV).rgb*1.37;
	} else if(pigment==2){
		float lattice=texture(pierced,UV).r;
		colour*=.278+1.117*lattice;
	} else if(pigment==3){
		vec3 wood=texture(timber,plane*vec2(.597,.341)).rgb;
		colour*=wood*1.68;
	} else if(pigment==5){
		float courses=local.y*5.486+.41*mineral;
		float edge=abs(fract(courses)-.5);
		float tile=(1.-smoothstep(.013,.121+fwidth(courses),edge))*(1.-smoothstep(.16,.53,fwidth(courses)));
		colour*=rough*(1.-.37*tile);
	} else if(pigment==6){
		float thread=texture(weave,UV).r;
		vec2 hem=min(UV,1.-UV);
		float rim=1.-smoothstep(.021,.043+fwidth(UV.x),min(hem.x,hem.y*4.89));
		colour=mix(signal*(.55+.517*thread)*(.531+.721*COLOR.r),vec3(.916,.617,.286),rim);
		if(marks>.0){
			// One to four brass drops. Centre odd tallies on the middle
			// of the panel and leave a clear gap between even tallies.
			float strip=(UV.x-.5)*5.+(marks-1.)*.5;
			float along=strip-clamp(floor(strip+.5),.0,marks-1.);
			float drop=length(vec2(along,(UV.y-.433)*3.37));
			float edge=clamp(.43*fwidth(strip),.013,.177);
			float wear=1.-smoothstep(.281-edge,.281+edge,drop);
			colour=mix(colour,vec3(1.267,1.072,.661),wear);
		}
	} else if(pigment==11 || pigment==12){
		float linen=texture(weave,plane*vec2(.561,.743)).r;
		vec2 edge=min(UV,1.-UV);
		float seam=min(edge.x,edge.y);
		float width=fwidth(seam)+.002;
		float band=(1.-smoothstep(.004,.007+width,abs(seam-.031)))*(1.-smoothstep(.02,.09,width));
		if(pigment==11){
			colour*=canvas_dye*mix(vec3(1.),vec3(.881,.451,.374),band);
		} else {
			if(cloth_tint.r<.999){
				colour*=mix(cloth_tint,vec3(.862,.609,.286),.827*band);
			} else {
				colour*=vec3(1.)+vec3(.382,1.691,1.321)*band;
			}
		}
		colour*=.632+.591*linen+mineral*.271;
		if(reed_mat && local.y<.029 && abs(surface.y)>.931){
			// Slightly uneven reed widths. Fade the warp first and keep
			// the broad woven pattern legible in the wide council shot.
			vec2 rush=local.xz*vec2(44.,29.)+.127*mineral;
			vec2 shape=abs(fract(rush)-.5);
			vec2 fuzz=fwidth(rush);
			vec2 gap=(1.-smoothstep(vec2(.014),vec2(.123)+fuzz,shape))
					*(1.-smoothstep(vec2(.127),vec2(.712),fuzz));
			float patch=texture(timber,local.xz*.719).r;
			colour*=vec3(.79,.74,.657)*(.691+.532*patch)*(1.-.347*gap.x-.176*gap.y);
		}
	} else if(pigment==14){
		if(abs(surface.y)>.714){
			float rows=local.z*1.472+.068*mineral;
			float lap=abs(fract(rows)-.5);
			float edge=(1.-smoothstep(.019,.056+fwidth(rows),lap))*(1.-smoothstep(.146,.38,fwidth(rows)));
			colour*=rough*(1.-.247*edge);
		} else {
			// Broken rock catches light on the quartz veins between beds.
			// Fade fine seams with distance so a sideways camera move
			// never turns them into alternating bright and dark stripes.
			float grain=texture(stone,vec2(plane.x+plane.y*.39,plane.y*3.1)*.84).r-.46;
			float stratum=plane.y*3.16+plane.x*.238+.647*mineral+.514*grain;
			float seam=abs(fract(stratum)-.5);
			float spread=max(.002,fwidth(stratum));
			float vein=(1.-smoothstep(.009,.021+spread,seam))*(1.-smoothstep(.064,.241,spread));
			colour*=rough*(.98+.517*grain+.261*vein);
		}
	}
	vec3 light=normalize(vec3(-.392,mix(.673,.218,dusk),.716));
	float face=smoothstep(-.624,.94,dot(n,light));
	vec3 daylight=mix(vec3(.416,.481,.621),vec3(1.184,1.078,.924),face);
	vec3 moonlight=mix(vec3(.211,.248,.386),vec3(.526,.489,.611),face);
	vec3 lit=colour*mix(daylight,moonlight,dusk);
	vec3 brass=vec3(1.,.645,.274);
	if(pigment==11 || pigment==12){
		// Golden light leaked from inside the pavilion and a small oval of
		// lamplight on the near curtain. Let the cool side face the field.
		vec3 delta=local-vec3(1.18,1.19,2.451);
		float near_lamp=1./(1.+dot(delta,delta)*1.823);
		float lining=1.-smoothstep(.22,2.761,length(local.xz));
		lit+=colour*brass*(.191*lining+1.341*near_lamp)*(.046+.817*dusk);
	}
	if(pigment==4 || pigment==5){
		vec3 half_ray=normalize(eye+light);
		float polish=pow(max(.0,dot(n,half_ray)),24.);
		float rim=pow(max(.0,1.-abs(dot(n,eye))),3.);
		float texture_grain=texture(timber,plane*vec2(.181,.486)).g-.35;
		lit*=.872+.861*mineral+.41*texture_grain;
		lit+=brass*(.261*polish+.137*rim+.12*face)*(.99-.46*dusk)*(pigment==4?1.:.33);
	}
	if(pigment==7){
		float core=1.-smoothstep(1.282,1.789,local.y);
		lit=mix(vec3(1.162,.211,.069),vec3(1.271,1.112,.619),core);
	} else if(pigment==9 || pigment==10){
		float flame=.928+.043*sin(TIME*6.923+local.x)+.029*cos(TIME*4.13-local.z);
		float lattice=texture(pierced,UV).r;
		float lamp=clamp((.573*lattice+.143)*(.524+.534*dusk),.0,1.);
		lit=colour*lamp+brass*flame*(pigment==10?.95:.027+.282*dusk);
	} else if(pigment==13){
		// The three drops and row of studs must read in the shade too.
		float gloss=pow(max(.0,dot(n,normalize(eye+light))),16.);
		lit=brass*(.573+.642*face)+vec3(1.,.932,.694)*gloss;
	} else if(pigment==15){
		bool court=length(local.xz)>2.;
		vec2 ripple=local.xz+(court?vec2(-5.71*sign(local.x),.0):vec2(.331,-.182));
		float ring=length(ripple)*34.-TIME*1.776;
		float gloss=pow(max(.0,sin(ring)),13.)*(1.-smoothstep(.48,1.54,length(ripple)));
		lit=colour*mix(vec3(.378,.474,.499),vec3(.202,.24,.291),dusk)+vec3(.143,.163,.192)*gloss;
		if(court){
			float wave=texture(stone,local.xz*vec2(.213,.671)+vec2(.013,-.032)*TIME).g-.457;
			vec2 p=abs(local.xz)+vec2(.821,.273)*wave;
			float frame=max(1.-smoothstep(3.083,4.917,p.x),smoothstep(7.71,11.9,p.x));
			float wall=smoothstep(6.55,9.73,p.y);
			vec3 sky=mix(vec3(.472,.63,.724),vec3(.212,.224,.413),dusk);
			lit=mix(lit,sky,(.352+wave*.192)*(1.-max(frame,wall)));
			lit=lit*(1.+wave*.831);
		}
	}
	if(scarred){
		// Use the same two positions across repeated curtain sections.
		// Soot clings to the burning bays and streaks up to the cornice.
		vec3 at=CAMERA_POSITION_WORLD-sight;
		float h=max(.0,at.y);
		float side=at.x-(at.x<.0?-12.837:16.363);
		if(at.z>-34.23 && abs(side)<6. && h<9.1){
			vec2 cut=at.xy*vec2(.319,.163);
			float soot=texture(timber,cut+.127*mineral).g;
			float curl=side-.184*h+.391*sin(h*1.313)+.674*soot;
			float radius=length(vec2(curl,h*.49));
			float streak=1.-smoothstep(1.486,4.611,radius+2.346*mineral+.812*soot);
			float gouge=smoothstep(.147,.431,.762*soot+.817*mineral);
			lit*=1.-streak*(.513+.427*gouge);
			if(embers){
				float pulse=.947+.053*sin(TIME*4.91+side);
				lit+=vec3(.461,.126,.031)*pulse*(.863+.481*dusk)/(1.+radius*radius*.613);
			}
		}
	}
	if(arrival){
		// Two pairs of watchfires beside the last medicine landing. The
		// warm cast stays fixed on the terrace as the coast moves.
		vec3 p=vec3(abs(local.x),local.yz);
		vec3 a=p-vec3(6.74,4.671,3.417);
		vec3 b=p-vec3(6.963,4.062,5.283);
		float heat=.429/(1.+dot(a,a)*.293)+.331/(1.+dot(b,b)*.267);
		float pulse=.961+.071*cos(TIME*4.73+sign(local.x)*2.39);
		lit+=vec3(1.,.379,.071)*heat*(.513+.561*dusk)*pulse*(.579+.482*colour.r);
	}
	lit*=.754+.246*smoothstep(-.076,.923,height);
	float depth=length(sight);
	vec3 atmosphere=mix(vec3(.767,.742,.642),vec3(.211,.193,.306),dusk);
	if(offshore)atmosphere=mix(vec3(.694,.799,.786),vec3(.362,.259,.402),dusk);
	float haze=offshore?.552*smoothstep(21.,89.,depth):.582*smoothstep(17.,132.,depth);
	ALBEDO=mix(lit,atmosphere,haze);
}
