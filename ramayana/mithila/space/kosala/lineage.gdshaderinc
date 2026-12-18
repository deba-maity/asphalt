// Relative changes on the unmapped head. Vertical bands fade to zero at
// the eyes, hairline, earlobes and base of the neck. Unlike scaling a
// whole head, this keeps the wet line and each lip shape registered.
uniform bool sculpted=false;
uniform vec4 face_shape=vec4(0.); // jaw, cheeks, nose, chin
uniform vec4 expression_lines=vec4(0.); // years, brow, temple, forehead mark
uniform vec3 skin_filter=vec3(1.);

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
	if(mark>0.){
		float y=p.y-(videha?.105:.116);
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
