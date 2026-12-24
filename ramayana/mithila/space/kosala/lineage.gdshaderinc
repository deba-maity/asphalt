// Relative changes on the unmapped head. Vertical bands fade to zero at
// the eyes, hairline, earlobes and base of the neck. Unlike scaling a
// whole head, this keeps the wet line and each lip shape registered.
uniform bool sculpted=false;
uniform int archer=0;
uniform vec4 face_shape=vec4(0.); // jaw, cheeks, nose, chin
uniform vec4 expression_lines=vec4(0.); // years, brow, temple, forehead mark
// Eyelid opening, outer canthus lift, nasal width and mouth width.
uniform vec4 likeness=vec4(0.);
uniform vec3 skin_filter=vec3(1.);
#include "res://mithila/space/kosala/profiles.gdshaderinc"

vec3 facial_structure(vec3 p){
	vec3 q=p;
	float front=smoothstep(.014,.072,p.z);
	float mid=1.-smoothstep(.012,.037,abs(p.x));
	float jaw=smoothstep(-.012,.026,p.y)*(1.-smoothstep(.033,.069,p.y));
	float cheek=smoothstep(.026,.054,p.y)*(1.-smoothstep(.059,.086,p.y));
	float bridge=smoothstep(.032,.049,p.y)*(1.-smoothstep(.059,.081,p.y));
	float chin=smoothstep(-.026,-.004,p.y)*(1.-smoothstep(-.001,.023,p.y));
	float brow=smoothstep(.089,.105,p.y)*(1.-smoothstep(.105,.134,p.y));
	float temple=smoothstep(.062,.086,p.y)*(1.-smoothstep(.096,.124,p.y));
	float flank=smoothstep(.017,.053,abs(p.x));
	q.x*=1.+front*(face_shape.x*jaw*flank+face_shape.y*cheek*flank+expression_lines.z*temple*flank);
	q.y-=front*(chin*face_shape.w+flank*cheek*expression_lines.x*.0024);
	q.z+=front*(mid*bridge*face_shape.z+flank*cheek*face_shape.y*.049+mid*chin*face_shape.w*.56+brow*expression_lines.y);
	// The brothers have the same basic expression rig. Pull the tail of
	// Rama's brow higher than the inner edge and break its arc over the
	// temple. The eye and its shaped lid keep their shared socket.
	if(archer!=0){
		float x=abs(p.x);
		float older=archer==1?1.:.0;
		float brow_y=smoothstep(.097,.108,p.y)*(1.-smoothstep(.112,.127,p.y))*front;
		float angle=smoothstep(.009,.039,x)-.56*smoothstep(.041,.063,x);
		float outside=smoothstep(.002,.014,x)*(1.-smoothstep(.051,.071,x));
		q.y+=brow_y*outside*(angle-.55)*mix(.00276,.00389,older);
		q.z+=brow_y*outside*mix(.0007,.0015,older);
		// The nose, jaw and the line from zygoma to mouth need to read
		// from both the side and the low camera over the brothers' bows.
		float line=1.-smoothstep(.003,.014,x);
		float nose=front*bridge*line;
		q.z+=nose*mix(-.00113,-.00056,older);
		q.y+=nose*mix(.00056,.00106,older);
		q.x-=p.x*(front*bridge*(1.-smoothstep(.011,.026,x)))*(.024+.028*older);
		float cheekbone=cheek*flank*front;
		q.y+=cheekbone*mix(.00047,.00148,older);
		q.z+=cheekbone*mix(.00142,.00058,older);
		float corner=front*jaw*smoothstep(.012,.028,x)*(1.-smoothstep(.028,.044,x));
		q.y+=corner*mix(.00124,.00071,older);
		q.x+=p.x*corner*mix(.019,-.021,older);
		// Keep a strong jaw angle on Rama. The front plane turns under
		// the lower lip, while Lakshmana's cheek rounds into a shorter jaw.
		float jaw_turn=front*smoothstep(-.015,.012,p.y)*(1.-smoothstep(.014,.051,p.y));
		vec2 chin_centre=vec2(p.x/.024,(p.y-.009)/.013);
		float pad=exp(-dot(chin_centre,chin_centre))*smoothstep(.059,.097,p.z);
		q.x+=p.x*jaw_turn*mix(-.051,-.024,older);
		q.y+=jaw_turn*flank*mix(.00326,.00164,older);
		q.z+=pad*mix(.00142,.00285,older);
		// Set the globe and lids together behind the orbital ridge. A
		// small asymmetry follows the outer brow, clear of the hairline.
		vec2 local=vec2((x-corneal_centre.x)/.029,(p.y-corneal_centre.y)/.016);
		float socket=exp(-dot(local,local))*front;
		q.z-=socket*mix(.00162,.00232,older);
		q.y+=brow_y*outside*p.x*.014;
		vec2 lip_area=vec2(p.x/.031,(p.y-.034)/.013);
		float lips=exp(-dot(lip_area,lip_area))*smoothstep(.067,.104,p.z);
		q.z+=lips*mix(.001,.00137,older);
		q.y-=lips*mix(.00051,.00095,older)*smoothstep(.009,.028,x);
	}
	if(videha){
		// Keep the eyelash geometry and the iris on the same moving surface.
		// Use smooth weights across each anatomical boundary. The bases of
		// the ears, the jewellery and the collar retain their exact fit.
		vec2 around=vec2(abs(p.x)-corneal_centre.x,p.y-corneal_centre.y);
		vec2 disc=around/vec2(.032,.021);
		float eyes=exp(-dot(disc,disc))*smoothstep(.049,.084,p.z);
		float inner=smoothstep(.0,.019,abs(p.x));
		q.y+=eyes*(likeness.x*around.y+likeness.y*around.x*inner);
		q.x+=eyes*likeness.x*.34*sign(p.x)*inner*around.x;
		q.z+=eyes*likeness.x*.012;
		q.y+=inner*brow*front*(around.x*likeness.y*.49+likeness.x*.004);
		vec2 nose=vec2(p.x/.016,(p.y-(princess?.061:.049))/.013);
		vec2 lips=vec2(p.x/.029,(p.y-(princess?.033:.024))/.013);
		float wings=exp(-dot(nose,nose))*smoothstep(.089,.108,p.z);
		float mouth=exp(-dot(lips,lips))*smoothstep(.066,.099,p.z);
		q.x+=p.x*(wings*likeness.z+mouth*likeness.w);
		q.y+=mouth*(.0015+.075*(p.y-.024))*inner;
		if(princess){
			// Blend the central lip to the lifting corners in three-quarter
			// views. Raise the lower cheek slightly with the mouth.
			vec2 corner=vec2((abs(p.x)-.027)/.016,(p.y-.032)/.022);
			float pad=exp(-dot(corner,corner))*smoothstep(.069,.104,p.z);
			q.y+=.00217*mouth*(1.-inner)+.00038*pad;
			q.z+=.00023*mouth+.00093*pad;
			q.x+=.004*p.x*pad;
			// The centre of the chin turns out under the lip before it
			// meets the jaw. Carry this curve through each spoken vowel.
			vec2 lower=vec2(p.x/.024,(p.y-.007)/.009);
			float cushion=exp(-dot(lower,lower))*smoothstep(.058,.092,p.z);
			float roll=smoothstep(-.013,-.004,p.y)*(1.-smoothstep(-.004,.007,p.y));
			// Let the chin curve end below the moving lower lip.
			float groove=smoothstep(.008,.014,p.y)*(1.-smoothstep(.014,.019,p.y));
			q.z+=.0047*cushion-mid*front*(.0046*roll+.00053*groove);
			q.y+=front*(.00148*roll+.00091*cushion)-.00094*mouth*inner;
			q.x+=p.x*(.044*cushion+.032*roll*front);
		}else{
			// Each performance uses the same set of phonemes, so shape the
			// working lips, lining and teeth together. Blend from the chin
			// through the cheeks without moving the neck or lobes.
			float years=expression_lines.x;
			float fullness=1.-years;
			vec2 smile=vec2((abs(p.x)-.032)/.011,(p.y-.023)/.017);
			float tip=exp(-dot(smile,smile))*smoothstep(.059,.092,p.z);
			float narrow=1.-smoothstep(.015,.043,abs(p.x));
			q.y+=mouth*narrow*(.00079-.00063*years);
			q.y+=tip*(.0037*fullness-.0006*years+likeness.y*.009);
			q.z+=mouth*(-.00064*fullness+.0002)+tip*.00138;
			q.z+=cheek*flank*front*(.0008+.0019*fullness);
			q.y+=cheek*flank*front*(.0024*fullness-.0014*years);
			q.y+=inner*brow*front*expression_lines.y*.67;
		}
		q.z-=wings*likeness.z*.006+mouth*likeness.w*.01;
		if(fitted_profile && !princess)q+=cast_profile(p);
	}
	return q;
}

vec3 finish_complexion(vec3 base,vec3 p,float grain){
	float frontal=smoothstep(.062,.093,p.z);
	float x=abs(p.x);
	vec3 c=base*skin_filter;
	float years=expression_lines.x;
	if(years>.0){
		float socket=length(vec2(x-.031,p.y-.086)*vec2(1.,1.62));
		float orbital=(1.-smoothstep(.003,.006,abs(socket-.023)))*(1.-smoothstep(.07,.082,p.y));
		float groove=x-.019-.32*(.047-p.y)+.0006*sin(p.y*154.);
		float fold=(1.-smoothstep(.001,.004,abs(groove)))*smoothstep(.013,.026,p.y)*(1.-smoothstep(.039,.052,p.y));
		float f=sin((p.y+.0037*sin(x*89.))*811.);
		float lines=smoothstep(.112,.123,p.y)*(1.-smoothstep(.133,.141,p.y))*(1.-smoothstep(.034,.058,x));
		c*=1.-frontal*years*(.13*orbital+.164*fold+.052*lines*f-.115*grain);
	}
	float mark=expression_lines.w;
	if(mark>0. && !videha){
		float y=p.y-.116;
		vec2 mark_pos=vec2(x,y)/vec2(.0041,.0045);
		if(mark>=2.)mark_pos=vec2(x,y)/vec2(.0023,.014);
		float circle=length(mark_pos);
		float edge=clamp(fwidth(circle),.16,.66);
		float a=(1.-smoothstep(1.-edge,1.+edge,circle))*smoothstep(.06,.086,p.z);
		vec3 bindi=mix(vec3(.73,.081,.026),vec3(.38,.012,.019),smoothstep(.32,.98,circle));
		if(mark>=3.)bindi=vec3(.849,.617,.256);
		c=mix(c,bindi,a);
	}
	return c;
}
