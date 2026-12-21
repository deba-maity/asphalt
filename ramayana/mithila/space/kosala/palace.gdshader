shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://mithila/space/promise/ford_shadow.gdshaderinc"
#include "res://mithila/space/kosala/chamber.gdshaderinc"

uniform sampler2D bark : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D cloth : source_color,filter_linear_mipmap,repeat_enable;
uniform vec3 carpet=vec3(.36,.081,.116);
uniform vec3 curtain=vec3(.57,.14,.11);
uniform vec3 evening=vec3(.84,.56,.436);
uniform float dusk=.31;
uniform float wick=1.;
uniform bool drapery=false;
uniform vec3 origin;
uniform bool furniture=false;
uniform bool repose=false;
varying vec3 place;
varying vec3 tint;
varying vec3 gleam;
varying vec3 world_n;
varying vec2 fibres;
varying flat float type;
varying float illuminant;

float flutter(float t){return .993+.048*sin(8.51*t)+.043*cos(2.795*t+.671);}

void vertex(){
	type=floor(COLOR.a*8.+.5);
	vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	place=world-origin;
	projected=project_shadow(world);
	float swing=flutter(TIME+place.z+.183*place.x);
	vec3 base=VERTEX;
	if(drapery){
		float hem=1.-smoothstep(.11,1.36,place.y);
		VERTEX.z+=hem*.055*sin(TIME*1.59+4.71*place.x);
	}
	if(type==6.){
		float tip=smoothstep(1.259,1.365,VERTEX.y);
		VERTEX.y+=.021*tip*sin(TIME*8.974+place.x);
		VERTEX.x+=.012*tip*sin(TIME*5.731+place.z);
	}
	vec3 light=normalize(vec3(-.46,.73,.39));
	vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	world_n=n;
	vec3 eye=normalize(CAMERA_POSITION_WORLD-world);
	vec3 gold=vec3(1.,.76,.41);
	vec3 shadow=vec3(.42,.38,.43);
	float key=smoothstep(-.83,.88,dot(light,n));
	float metal=float(type==2.);
	float cloth_mask=float(type==3.);
	float rim=pow(clamp(1.-abs(dot(n,eye)),.0,1.),2.);
	float sheen=pow(max(.0,dot(n,normalize(eye+light))),mix(8.,32.,metal));
	vec3 body=COLOR.rgb;
	if(type==3.&&drapery)body=curtain;
	vec3 ambient=mix(shadow,vec3(1.15,1.037,.91),key);
	vec3 bounce=vec3(.88,.491,.213);
	float edge=smoothstep(.0,.28,place.y);
	float drop=mix(.847,.474,smoothstep(.71,3.32,place.y));
	float fade=smoothstep(.0,5.71,abs(place.z));
	vec3 reflection=reflect(-eye,n);
	float windows=smoothstep(.21,.55,cos(reflection.x*14.)*sin(reflection.y*9.));
	vec3 sun=vec3(1.195,.897,.568);
	vec3 rays=to_lamp(world,place.x<0.?-1.:1.);
	float nearby=wick*1.53/(1.13+dot(rays,rays));
	illuminant=nearby;
	vec3 fill=vec3(.39,.367,.468)+vec3(.31,.19,.09)*key;
	vec3 skylight=vec3(.119,.168,.254)*smoothstep(-.6,.7,dot(n,normalize(vec3(-.77,.23,-.49))));
	vec3 lit=mix(ambient*.828,fill*.712+skylight,dusk)+nearby*bounce*swing*(.46+1.04*dusk);
	lit*=mix(.87,1.,edge)*mix(1.,.79,fade);
	tint=body*lit;
	gleam=sun*((.037+.39*metal)*sheen+(.052+.117*metal)*rim*key);
	gleam+=gold*metal*(.034+.187*windows+.183*nearby+.167*rim);
	if(type==6.){
		tint=mix(vec3(.149,.072,.032),vec3(1.5,1.19,.746),wick);
		gleam=vec3(.0);
	}
	fibres=base.xz*vec2(.68,.62)+base.y*vec2(.128,.731);
	if(type==3.)fibres*=2.51;
}

float border(vec2 x){
	vec2 r=fract(x)-.5;
	float diamond=abs(r.x)+abs(r.y);
	return (1.-smoothstep(.03,.077,abs(diamond-.292)))+.7*(1.-smoothstep(.01,.074,length(r)));
}

vec3 woven(vec2 p,float grain){
	vec2 edge=vec2(2.66,4.42)-abs(p);
	float f=min(edge.x,edge.y);
	float g=edge.x<edge.y?p.y:p.x;
	float band=1.-smoothstep(.0,.009,min(abs(f-.065),abs(f-.321))-.012);
	float motif=border(vec2(g/.244,(f-.059)/.269))*step(.082,f)*step(f,.298);
	float line=(1.-smoothstep(.011,.021,abs(f-.362)))*.73;
	float radial=length(p);
	float petal=.561+.273*pow(abs(cos(atan(p.x,p.y+.00001)*6.)),1.3);
	float wheel=1.-smoothstep(.013,.032,abs(radial-petal));
	wheel+=.79*(1.-smoothstep(.008,.024,min(abs(radial-1.024),abs(radial-.306))));
	vec3 base=carpet*(.68+.744*grain+.044*border(p*2.81));
	return mix(base,vec3(.892,.576,.243)*(.64+.57*grain),min(1.,.57*wheel+band+motif+line));
}

// A brocade motif in physical units. Shade each head cushion on the
// curved case instead of projecting the same pattern across the whole
// bench. Fade the thread and the narrow borders with the lens footprint.
float thread(float d,float width,float px) {
	return 1.-smoothstep(max(.0,width-px),width+px,abs(d));
}
float rosette(vec2 p,float px) {
	float radius=length(p);
	float a=atan(p.y,p.x+.00001);
	float petal=.225+.132*cos(8.*a+.39);
	float blossom=thread(radius-petal,.031,px);
	float leaf=smoothstep(.53,1.,sin(8.*a+1.6))*(1.-smoothstep(.08,.415,radius));
	float inner=thread(radius-.137,.028,px);
	return clamp(blossom+.84*inner+.46*leaf,.0,1.);
}

vec3 brocade(vec3 c,vec3 n,vec3 eye){
	vec3 q=place+vec3(.0,.0,repose?2.51:2.31);
	vec2 weave=q.xy;
	float hem=0.;
	float filigree=0.;
	float raised=0.;
	float depth=1.;
	float power=.29;
	float size=.133;
	if(drapery){
		weave.x+=.032*sin(12.3*q.x+q.y*.18);
		float selvage=abs(mod(abs(q.x)+.515,1.03)-.515);
		hem=thread(selvage-.103,.015,.007)+thread(selvage-.057,.006,.006);
		power=.265;
		size=.192;
	}else if(repose){
		// The head cushions, seat and armrests each have a different
		// warp direction. Darken the inner seams that touch the frame.
		if(q.z<-.139 && place.y>.527){
			float centre=-.822+.55*clamp(round((q.x+.822)/.55),.0,3.);
			weave-=vec2(centre,.749);
			vec2 scaled=abs(weave)/vec2(.282,.236);
			float radius=pow(pow(scaled.x,2.8)+pow(scaled.y,2.8),.35714);
			float blur=clamp(fwidth(radius),.002,.126);
			hem=thread(radius-.886,.023,blur)+.86*thread(radius-.751,.016,blur);
			filigree=rosette(weave/.393,blur*.56)*.713;
			raised=thread(radius-.606,.047,blur);
			float tuck=1.-smoothstep(.147,.439,radius);
			depth=(1.-.48*tuck)*(1.-.26*smoothstep(.901,1.157,radius));
			power=.193;
			size=.096;
		}else if(place.y>.527){
			vec2 axis=vec2(abs(q.x)-.999,q.y-.66);
			weave=vec2(q.z,.139*atan(axis.y,axis.x+.0001));
			hem=thread(q.z-.272,.009,.004)+.73*thread(q.z+.047,.006,.004);
			if(q.z>.448){
				weave=axis;
				filigree=rosette(axis/.31,.032);
			}
			depth=.743+.257*smoothstep(.524,.673,q.y);
			size=.109;
			power=.434;
		}else{
			weave=vec2(q.x,q.z+.003)*vec2(1.,.936);
			if(abs(n.y)<.5)weave.y=place.y;
			hem=thread(place.y-.438,.008,.007);
			depth=1.-.49*(1.-smoothstep(.028,.31,abs(q.z+.19)));
			size=.119;
		}
	}else{
		hem=thread(abs(q.x)-.574,.014,.008)+.84*thread(abs(q.x)-.515,.009,.007);
		power=.229;
	}
	vec2 texel=weave/size;
	texel.x+=.196*sin(texel.y*3.141593);
	vec2 cell=fract(texel)-.5;
	float pixel=clamp(length(fwidth(texel)),.006,.7);
	float coverage=1.-smoothstep(.114,.417,pixel);
	float diamond=thread(abs(cell.x)+abs(cell.y)-.436,.018,pixel*.5);
	float petals=rosette(cell,.68*pixel);
	float stamen=1.-smoothstep(.052,.108+pixel,length(cell));
	float raised_thread=coverage*(.37*diamond+.764*petals+stamen);
	float stitch=clamp(power*raised_thread+.69*hem+filigree,.0,1.);
	float grazing=pow(1.-clamp(abs(dot(n,eye)),.0,1.),2.);
	vec3 gold=vec3(.862,.585,.241)*(.547+.227*n.y+illuminant*2.1);
	float lustre=.728+.398*pow(abs(dot(n,normalize(eye+vec3(-.47,.73,.46)))),9.);
	vec3 velvet=c*(1.103+.087*raised)+grazing*vec3(.091,.079,.111);
	return mix(velvet,gold*lustre,stitch)*depth;
}

void fragment(){
	vec3 c=tint;
	vec3 glint=gleam;
	if(place.y<.001&&type==1.&&!furniture){
		vec2 p=place.xz;
		vec2 e=abs(fract(p/.875)-.5);
		float seam=smoothstep(.471,.499,max(e.x,e.y));
		float grain=texture(cloth,p*vec2(.719,.591)).r;
		float stripe=.53+.47*sin(.79*sin(p.y*1.8)+p.x*5.06+p.y*3.59);
		float inset=1.-smoothstep(.018,.052,abs(length(e)-.38));
		c=vec3(.761,.519,.307)*(.956+.12*grain-.42*seam+.18*inset);
		if(max(abs(p.x)-2.66,abs(p.y)-4.42)<.0)c=woven(p,grain);
		float seat=1.-smoothstep(.17,1.548,length((p-vec2(.0,-2.319))*vec2(.951,1.19)));
		float columns=1.-smoothstep(.07,1.01,length(vec2(abs(p.x)-3.56,abs(p.y)-2.84)));
		float pots=1.-smoothstep(.054,.593,length(abs(p)-vec2(2.17,2.26)));
		float occlusion=1.-.46*seat-.35*columns-.41*pots;
		float sunbeam=smoothstep(.41,.76,stripe)*(1.-.136*length(p));
		vec3 light=mix(vec3(.78,.706,.69)+sunbeam*vec3(.25,.198,.124),vec3(.39,.358,.415),dusk);
		vec2 pool=to_lamp(place+origin,place.x<.0?-1.:1.).xz;
		light+=wick*vec3(.381,.262,.106)*flutter(TIME)/(1.27+dot(pool,pool));
		c*=occlusion*light*crossing_light();
		glint=vec3(.0);
	}else if(type==8.){
		float upper=smoothstep(.33,2.97,place.y);
		vec3 bottom=mix(vec3(.435,.44,.361),vec3(.093,.091,.138),dusk);
		c=mix(bottom,evening,upper);
		c+=.079*pow(max(.0,cos(5.1*place.x)*sin(5.29*place.z)),3.);
		glint=vec3(.0);
	}else if(type==3.)c*=.789+.48*texture(cloth,fibres).g;
	else if(type==1.||type==2.)c*=.781+.726*texture(bark,fibres*vec2(1.77,.66)).g;
	vec3 n=normalize(world_n);
	vec3 incident=normalize(place+origin-CAMERA_POSITION_WORLD);
	vec3 reflected=reflect(incident,n);
	if(type==3. && furniture)c=brocade(c,n,-incident);
	if(type==2.){
		// The reflected window runs along the polished edges of brass.
		float split=abs(fract(.5+(reflected.z+.64*reflected.y)*3.16)-.5);
		float opening=smoothstep(.14,.83,-reflected.x)*smoothstep(-.38,.19,reflected.y);
		float glimmer=opening*(.13+.48*smoothstep(.15,.29,split));
		vec3 gold=vec3(1.,.794,.45);
		glint*=.63;
		glint+=gold*glimmer*(1.-.65*dusk);
		vec3 r=to_lamp(place+origin,place.x<0.?-1.:1.);
		float near=dot(reflected,normalize(r));
		glint+=vec3(1.,.65,.214)*wick*pow(max(.0,near),22.)*.71;
		c*=.92+.25*reflected.y;
	}
	if(type!=8.&&type!=6.){
		// Shafts cast by the west lattice onto the weave and carved stone.
		vec2 at=place.zy+vec2(-.636,.283)*(place.x+6.153);
		float band=abs(fract((at.x+.492)/3.109+.5)-.5);
		float border=1.-smoothstep(.265,.486,band);
		float leaf=.5+.5*cos(11.63*at.x)*cos(10.08*at.y);
		float pattern=(.323+.677*leaf)*border*(1.-smoothstep(2.7,3.78,at.y));
		float fill=clamp(dot(n,normalize(vec3(-.77,.23,-.49)))+.21,.0,1.);
		c*=.92+pattern*fill*mix(vec3(1.38,1.1,.777),vec3(.172,.276,.412),dusk);
	}
	float back=smoothstep(2.8,7.3,length(place.xz));
	vec3 haze=mix(vec3(.739,.457,.216),vec3(.199,.184,.203),dusk);
	ALBEDO=mix(c+glint,haze,back*.083);
}
