shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform float dusk=0.;
uniform float sightline=0.;
uniform bool garden_wood=false;
uniform bool walls=false;
uniform bool thatch=false;
uniform bool curtains=false;
uniform vec3 pigment=vec3(1.);
uniform sampler2D bark : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D fabric : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 tint;
varying vec3 sparkle;
varying vec3 local;
varying flat float kind;

void vertex(){
	if(curtains){
		float loose=(1.-smoothstep(.0,1.17,VERTEX.y))+.38*sin(3.14159*clamp((VERTEX.y-1.39)/1.89,.0,1.));
		VERTEX.z+=loose*(.123*sin(2.462*TIME+VERTEX.x*2.33)+.037*cos(5.117*TIME-VERTEX.x*1.66));
	}
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-p);
	vec3 sun=normalize(vec3(-.36,.73,.56));
	kind=floor(COLOR.a*8.+.5);
	local=VERTEX;
	vec3 gold=vec3(1.,.76,.41);
	float metal=float(kind==2.);
	float key=smoothstep(-.54,.85,dot(sun,n));
	float rim=pow(1.-abs(dot(n,eye)),3.);
	vec3 colour=COLOR.rgb;
	if (kind==4.) colour*=pigment;
	float occlusion=.72+.28*smoothstep(-.09,.69,VERTEX.y);
	vec3 day=mix(vec3(.45,.397,.379),vec3(1.28,1.2,1.093),key)+max(.0,n.y)*.085;
	vec3 lamp=vec3(.39,.4,.56)+max(.0,dot(sun,n))*vec3(.73,.51,.257);
	tint=colour*mix(day,lamp,dusk)*occlusion;
	float glitter=pow(max(.0,dot(normalize(eye+sun),n)),mix(12.,59.,metal));
	sparkle=gold*((.036+.53*metal)*glitter+(.084+.15*metal)*rim*key);
	if(walls){
		// Only the inward side of a woven wall receives the deep shade.
		// Use the eye and the house axes, even on the round cane surfaces.
		vec2 view=vec2(dot(eye,MODEL_MATRIX[0].xyz),dot(eye,MODEL_MATRIX[2].xyz));
		float facing=abs(local.z)>1.79 ? view.y*sign(local.z) : view.x*sign(local.x);
		float interior=(1.-smoothstep(-.124,.043,facing))*smoothstep(.062,.312,local.y);
		float corners=smoothstep(1.9,2.61,abs(local.x))*smoothstep(1.29,1.93,abs(local.z));
		float lighting=(1.-.36*corners)*(1.-.61*interior);
		tint*=lighting;
		sparkle*=lighting;
	}
	if(kind==7.){
		float film=pow(clamp(1.-abs(dot(eye,n)),.0,1.),2.);
		tint=colour*(.49+key*.78);
		sparkle=vec3(.082,.067,.064)*film*key+vec3(.13,.102,.098)*glitter;
	}
	if(kind==6.){tint=colour*1.41;sparkle=gold*.23;}
	if(kind==5.){
		VERTEX.y+=.014*sin(local.z*2.8+TIME*8.);
		tint=vec3(.79,.854,.82);
	}
}

void fragment(){
	// Clear the view to the actors through individual grove trees. The
	// roots and crowns beyond the focal plane remain in the scene.
	if(sightline>0. && -VERTEX.z<sightline) {
		float fraction = -VERTEX.z/sightline;
		float slope = length(VERTEX.xy)/max(.1,-VERTEX.z);
		float radius = mix(1.2,.23,smoothstep(.24,.97,fraction));
		float edge = smoothstep(radius-.11,radius+.11,slope);
		float cover = max(edge,smoothstep(.91,1.,fraction));
		float rank = fract(52.982 * fract(dot(floor(FRAGCOORD.xy), vec2(.06711056,.00583715))));
		if(cover<=rank)discard;
	}
	vec3 c=tint;
	vec2 uv=local.xz*vec2(.79,.51)+local.y*vec2(.098,.861)+local.x*vec2(.12,.11);
	if(garden_wood && kind==1.){
		// The branch generator carries an unbroken UV frame around each
		// bend. The grain turns with the limb when an orchard tree falls.
		vec2 chip=texture(bark,UV*vec2(1.16,.77)).rg;
		float curl=.057*(chip.r-.417)+.0095*sin(UV.y*12.55+local.z);
		vec2 split=texture(bark,UV*vec2(2.61,.877)+vec2(curl,.381)).rg;
		float grain=sin((UV.x+curl)*56.549+split.r*2.17);
		float fissure=smoothstep(.576,.943,grain)*(.84-.441*split.g);
		c*=.721+.612*chip.r+.436*split.g-.276*fissure;
		float moss=(1.-smoothstep(.11,.94,local.y+.61*(chip.g-.317)));
		c=mix(c,c*vec3(.637,1.039,.615),moss*smoothstep(.158,.571,split.g));
	}else if(kind==1.||kind==2.){
		float vein=texture(bark,uv*vec2(1.23,.477)).g;
		c*=.783+min(.48,vein*.913);
	}
	if(kind==8.){
		vec2 stone=vec2(.31*local.x+.463*local.z,.717*local.y+.026*local.x);
		float erosion=texture(bark,stone*vec2(.944,.891)).g;
		float grit=texture(bark,stone.yx*2.917).r;
		float vein=smoothstep(.64,.985,sin(stone.y*17.6+1.151*grit-.73*erosion));
		c*=.683+erosion*.63+grit*.193+vein*.124;
	}
	if(kind==4.)c*=.889+.205*texture(fabric,uv*vec2(2.45,3.62)).r;
	if(kind==7.){
		// Strands combed from the hairline to a tied knot, faded in the distance.
		float arc=atan(local.x,local.z+.042)+local.y*5.2;
		float phase=arc*171.+sin(arc*5.+local.y*107.);
		float strand=(1.-smoothstep(.53,3.4,fwidth(phase)))*cos(phase);
		c*=.82+.43*texture(bark,uv*vec2(12.,3.1)).r+.136*strand;
	}
	if(kind==3.){
		c*=.79+.41*texture(fabric,uv).r;
	}
	if(walls && kind==0.){
		// Each upright cane has its own spacing between nodes. Derive the
		// stem from the surrounding wall's actual pitch in metres.
		bool gable=abs(local.z)>1.805&&abs(local.x)<2.556;
		float across=gable?local.x/.126:(local.z+1.874)/.124;
		float stem=floor(across+.5);
		float seed=fract(sin(stem*12.733+2.744)*542.331);
		float row=local.y*mix(2.246,2.946,seed)+seed*.97;
		float band=abs(fract(row)-.49);
		float footprint=clamp(fwidth(local.y)*2.82,.002,.36);
		float joint=1.-smoothstep(.018,.044+footprint,band);
		float lip=1.-smoothstep(.006,.014+footprint,abs(band-.036));
		float near_view=1.-smoothstep(.046,.191,footprint);
		vec2 fibres=vec2(across*.31,local.y*.382+seed);
		vec2 reed=texture(bark,fibres).gr;
		float edge=smoothstep(.257,.54,abs(across-stem));
		c*=.821+.641*reed.x-.198*edge;
		c*=1.+near_view*(.166*lip-.308*joint);
		float base=1.-smoothstep(.017,.306+reed.y*.58,local.y);
		c*=mix(vec3(1.),vec3(.599,.671,.653),base);
	}
	if(thatch && kind==0.){
		float x=abs(local.x);
		vec2 weave=vec2(local.z*2.11,x*.633);
		vec2 leaf=texture(bark,weave).rg;
		float edge=abs(fract(x/.61+.13+.094*leaf.g)-.5);
		float rib=local.z*107.+x*14.4+leaf.x*2.4;
		float fibres=cos(rib)*(1.-smoothstep(.48,3.18,fwidth(rib)));
		c*=vec3(.83,.928,.74)*(.831+.71*leaf.y+.14*edge+.077*fibres);
		// Green under the ridge. Straw gold on tips exposed to the sun.
		float dry=smoothstep(2.31,3.13,x+.2*leaf.x)+smoothstep(2.33,2.64,abs(local.z));
		c*=mix(vec3(1.),vec3(1.27,1.048,.842),min(1.,dry));
		float lap=smoothstep(.426,.499,edge);
		c*=1.-.234*lap-.213*(1.-smoothstep(.0,.31,x));
	}
	if(walls){
		// Deep eaves, the inner wall and the strip of sun from the doorway.
		float floor_level=1.-smoothstep(.06,.41,local.y);
		float entrance=(1.-smoothstep(.32,.92,abs(local.x-.19+.194*local.z)))*smoothstep(.13,1.86,local.z);
		float window=(1.-smoothstep(.487,.648,abs(local.x-1.882+.23*local.z)))
			*(1.-smoothstep(.34,.53,abs(local.z-.284)));
		float daylight=.41+.58*entrance+.326*window*(1.-dusk);
		float shade=mix(1.-.42*smoothstep(1.37,2.26,local.y),daylight,floor_level);
		c*=shade;
	}
	ALBEDO=c+sparkle;
}
