shader_type spatial;
render_mode unshaded,cull_disabled;
#include "res://mithila/space/promise/lamplight.gdshaderinc"
#include "res://mithila/space/promise/occluders.gdshaderinc"
#include "res://mithila/space/promise/reflection.gdshaderinc"

uniform vec3 stone=vec3(.024,.351,.268);
uniform bool headcloth=false;
uniform bool burnished=false;
uniform vec3 velvet=vec3(.229,.041,.062);
varying vec3 sight;
varying vec3 surface;
varying vec3 evening;
varying vec3 object_p;

void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	sight=CAMERA_POSITION_WORLD-p;
	surface=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	object_p=VERTEX;
	evening=vec3(1.);
	if(sunset>.001) evening=lit_at_dusk(p,surface,normalize(sight),TIME,.34);
	vec2 lit=actor_light(p,surface,.18);
	evening*=sqrt(lit.x)*(.71+.29*lit.y);
}

void fragment(){
	vec3 n=normalize(surface);
	vec3 v=normalize(sight);
	n*=dot(n,v)<.0 ? -1. : 1.;
	float ndv=clamp(dot(n,v),.0,1.);
	vec3 key=normalize(vec3(-.46,.72,.55));
	vec3 h=normalize(v+key);
	float spec=max(dot(h,n),.0);
	float direct=smoothstep(-.38,.81,dot(n,key));
	float sky=clamp(n.y*.5+.5,.0,1.);
	float rim=pow(1.-ndv,3.);
	vec3 r=reflect(-v,n);
	vec3 room=nearby_light(r);
	float shine=pow(spec,58.);
	float gloss=pow(spec,17.);
	float edge=clamp(length(fwidth(n))*.68,.0,1.);
	vec3 foil=vec3(.929,.604,.249)*(.133+.317*direct+.82*room);
	foil+=vec3(1.,.865,.596)*((.422*shine+.146*gloss)*(1.-.67*edge)+.134*rim);
	vec3 dark=vec3(.418,.172,.054)*(.42+.63*direct+.11*sky);
	vec3 color=foil;
	float label=COLOR.r;
	if(label>.79){
		// Cloth backing seen between and just below the raised metal.
		color=velvet*(.43+.51*direct+.16*sky)+vec3(.052,.019,.011)*rim;
		if(headcloth && label<.96) color=vec3(.103,.073,.052)*(.517+.596*direct);
		if(label>.96){
			float pleat=.5+.5*cos(100.531*UV.x+UV.y*2.148);
			color*=.72+.64*pleat;
			if(headcloth){
				float grain=cos(6.283185*(UV.x*64.+UV.y*5.));
				color*=.87+.14*grain;
				color+=vec3(.043,.079,.086)*rim;
			}
			color+=vec3(.071,.043,.014)*gloss;
		}
	}else if(label>.54){
		// The dark upper pavilion contrasts with a deeper transmitted
		// pool of colour in the lower half of each stone.
		float pool=pow(max(.0,dot(n,-key)),1.42);
		color=stone*(.32+.5*direct+1.43*pool+.24*(1.-sky));
		color+=(stone.r>.3?vec3(.922,.181,.075):vec3(.367,.779,.543))*.23*pool;
		color+=room*(.113+.31*rim)+vec3(.98,.971,.864)*(.83*shine+.116*gloss);
	}else if(label>.34){
		vec3 pearl=mix(vec3(.541,.435,.336),vec3(.982,.921,.791),direct);
		color=pearl*(.811+.18*sky)+room*.097+.241*gloss+vec3(.106,.109,.166)*rim;
	}else if(label>.11){
		// Cut two mirrored runs of leaf work into the central band. Fade
		// the very fine engraving when it is smaller than one display pixel.
		vec2 p=vec2(36.*UV.x,UV.y);
		float fade=1.-smoothstep(.082,.75,fwidth(p.x));
		float border=1.-smoothstep(.041,.084,min(p.y,1.-p.y));
		float u=fract(p.x+.25)-.5;
		float w=(p.y-.54)*1.42;
		float vine=abs(w-.12*sin(p.x*6.28318));
		float leaf=length(vec2(3.48*u,9.17*(abs(w)-.18-abs(u)*.37)));
		float outline=1.-smoothstep(.074,.28,abs(leaf-.77));
		float line=1.-smoothstep(.015,.053,vine);
		float print_mask=clamp(max(line,outline)*fade+border,.0,1.);
		vec3 sunk=mix(dark,foil,.517+.113*gloss);
		color=mix(sunk,foil+vec3(.103,.072,.027),print_mask);
	}
	if(label<=.79) {
		// A narrow highlight crossing the chased metal and a softer
		// reflection in the rounded gems. Broaden both over tiny facets.
		vec3 card=normalize(.68*INV_VIEW_MATRIX[2].xyz-.57*INV_VIEW_MATRIX[0].xyz+vec3(.0,.58,.0));
		float shine_card=pow(max(.0,dot(r,card)),mix(59.,7.,edge));
		float opening=smoothstep(-.46,.79,r.y);
		float moss=pow(max(.0,dot(r,normalize(vec3(.785,.65,-.154)))),12.);
		vec3 reflection=vec3(.829,.763,.694)*shine_card*(1.-.59*edge);
		reflection+=vec3(.216,.247,.276)*moss;
		if (wedding_fire) {
			vec3 centre=CAMERA_POSITION_WORLD-sight;
			vec3 torch=normalize(vec3(.0,.791,-1.25)-centre);
			float flicker=flutter(TIME);
			reflection+=vec3(1.,.555,.177)*pow(max(.0,dot(r,torch)),mix(21.,7.,edge))*flicker*.59;
		}
		if (label>.54) color+=reflection*(.76+.22*rim)+stone*opening*.127;
		else color=color*vec3(1.092,1.127,1.078)+reflection*vec3(.93,.758,.498);
	}
	if(burnished){
		// Each gold strip has a darker hammered bed with its own
		// reflected horizon. Only polished rims return the hard sun.
		float depth=smoothstep(-.57,.38,r.y);
		float horizon=1.-smoothstep(.036,.19+edge,abs(r.y-.048));
		vec3 specular=vec3(.947,.846,.669)*shine*(1.-.78*edge);
		if(label<.34){
			vec3 patina=mix(vec3(.549,.46,.393),vec3(.963,.935,.89),depth);
			float bevel=label>.11?.67+.27*smoothstep(.18,.44,abs(UV.y-.5)):.91;
			color*=patina*bevel;
			color+=vec3(.169,.119,.087)*horizon*(1.-edge)+specular*.47;
			color+=vec3(.077,.089,.116)*sky*rim;
		}else if(label>.54 && label<=.79){
			// The rim of a cabochon catches the sky over a dark bezel.
			color*=.58+.49*smoothstep(.16,.91,ndv);
			color+=vec3(.129,.151,.165)*horizon*(1.-edge)+specular*.27;
		}else if(label>.79){
			// A broad satin return resolves even when individual pleats
			// become smaller than a pixel in the assembly memory.
			float thread=sin(397.61*UV.x+7.32*UV.y);
			float sharp=1.-smoothstep(.002,.012,fwidth(UV.x));
			color*=.84+.076*thread*sharp;
			color+=vec3(.117,.088,.079)*(.49*rim+.33*gloss);
		}
	}
	vec3 light=color*evening;
	vec3 excess=max(vec3(.0),light-.793);
	ALBEDO=light-excess+excess/(1.+2.664*excess);
}
