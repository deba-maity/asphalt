shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://mithila/space/skylight.gdshaderinc"
#include "res://mithila/space/weather.gdshaderinc"
uniform sampler2D hills : source_color, filter_linear_mipmap, repeat_enable;
uniform float dusk = 0.;
varying vec3 local;
varying vec3 point;
varying vec3 normal_world;
varying flat vec4 carving;

void vertex(){
	local=VERTEX;
	carving=INSTANCE_CUSTOM;
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
float reflected_form(vec3 delta,vec3 reflected,vec3 axes) {
	// Closest approach of the disturbed ray to an ellipsoid. Only the
	// front half-ray counts. The water softens details smaller than a ripple.
	vec3 o=delta/axes;
	vec3 d=reflected/axes;
	float t=max(.0,-dot(o,d)/max(.001,dot(d,d)));
	vec3 r=o+t*d;
	return 1.-smoothstep(.71,1.37,dot(r,r));
}

void fragment(){
	vec3 eye=normalize(CAMERA_POSITION_WORLD-point);
	vec2 p=local.xz;
	float r=length(p);
	float wave=sin(dot(p,vec2(2.617,-3.982))+1.244*TIME+.742*sin(p.y));
	float fall=sin(r*14.1-TIME*3.11+.571*wave);
	float bounce=cos(dot(p,vec2(-2.179,-6.379))+wave*1.174-TIME*.861);
	vec3 n=normalize(vec3(.021*wave+.033*fall,1.,.02*bounce+.016*fall));
	// Paired rings travel out from the eight falling ribbons of water.
	// Angle is reduced into one bay of the octagonal fountain.
	float arc=mod(atan(p.y,p.x)+6.2831853,.78539816)-.39269908;
	float spread=length(vec2(r*cos(arc)-2.38,r*sin(arc)));
	float echo=sin(27.4*spread-7.4*TIME+.771*wave)*exp(-1.163*spread);
	n=normalize(n+vec3(.029*echo,.0,.044*echo));
	vec3 reflected=reflect(-eye,n);
	vec3 sky=valley(hills,reflected,min(1.,dusk*1.59),false,1.31);
	sky=weather(sky,reflected,min(1.,dusk*1.59),1.31,CAMERA_POSITION_WORLD.xz);
	// Reflect the central carved bowl in pool space, independent of
	// viewing angle. Disturb the reflected edge at the impact points.
	float across=max(.12,length(reflected.xz));
	float closest=max(.0,-dot(reflected.xz,p)/(across*across));
	float height=closest*reflected.y+local.y;
	float side=length(p+closest*reflected.xz);
	float wide=.51+.886*(1.-smoothstep(.46,.68,height))+.98*smoothstep(1.86,2.29,height);
	float centre=(1.-smoothstep(wide-.038,wide+.084,side))*(1.-smoothstep(2.29,2.44,height));
	float glint=smoothstep(.34,.921,fall*.36+wave*.39+.43*bounce);
	vec3 stone=vec3(.658,.384,.239)*(.628+.201*wave+.321*glint);
	sky=mix(sky,stone,.821*centre);
	float plinth=1.;
	if(local.y<.22 && dot(carving.xy,carving.xy)>.01) {
		// Track the corner reserved for the hamsa. The bend of the neck
		// stays visible in ripples without a second camera or render target.
		vec2 delta=p-(2.*carving.xy-1.)*8.059;
		float d2=dot(delta,delta);
		if(d2<32.) {
			vec2 fore=normalize(2.*carving.zw-1.);
			mat2 into=mat2(vec2(fore.y,fore.x),vec2(-fore.x,fore.y));
			vec2 q=into*delta;
			vec2 ray=into*reflected.xz;
			vec3 o=vec3(q.x,local.y,q.y);
			vec3 d=vec3(ray.x,reflected.y,ray.y);
			float foot=reflected_form(o-vec3(.0,.247,.0),d,vec3(.492,.341,.489));
			float body=reflected_form(o-vec3(.0,.786,-.031),d,vec3(.408,.36,.717));
			float neck=reflected_form(o-vec3(.0,1.34,.484),d,vec3(.157,.524,.195));
			float head=reflected_form(o-vec3(.0,1.752,.68),d,vec3(.147,.146,.257));
			float bird=max(body,max(neck,head));
			float local_fade=1.-smoothstep(14.,32.,d2);
			sky=mix(sky,vec3(.414,.203,.111),foot*local_fade);
			sky=mix(sky,vec3(.792,.663,.477)*(.89+.14*wave),bird*local_fade);
			plinth=.46+.54*smoothstep(.21,1.26,d2);
		}
	}
	float rim=1.-clamp(dot(eye,n),.0,1.);
	// A glimpse of the submerged tile pattern at a steep viewing angle.
	vec2 bottom=fract(p*4.39+.334*n.xz+vec2(.103*fall,.09*bounce));
	float grout=min(.5-abs(.5-bottom.x),.5-abs(.5-bottom.y));
	float visible=1.-smoothstep(.019,.097,length(fwidth(p)));
	vec3 deep=vec3(.073,.296,.298)*(.961+.086*wave+.093*bounce);
	deep*=1.-.27*visible*(1.-smoothstep(.0,.066,grout));
	float bowl=local.y>.242?1.41:6.59;
	float edge=local.y>.242?r:max(abs(p.x),abs(p.y));
	vec3 pool=mix(deep,sky*vec3(.783,.926,1.),.271+.676*rim*rim);
	float core=local.y>.242?.48:1.48;
	pool*=plinth*(.708+.292*smoothstep(.0,.761,min(bowl-edge,r-core)));
	float caustic=smoothstep(.672,.95,.369*wave+.415*fall+.291*bounce);
	pool+=vec3(.266,.537,.492)*caustic*visible*plinth;
	pool+=vec3(.499,.674,.68)*(.24*abs(echo)+.631*exp(-9.37*spread));
	pool+=vec3(.482,.396,.25)*glint*rim*rim*rim*.61;
	if(local.y>.338){
		// Thin arcs catch the sky and break up near the bottom.
		float foam=sin(25.*r+TIME*7.4)*.43+.5;
		float white=pow(1.-clamp(abs(dot(normalize(normal_world),eye)),.0,1.),1.7);
		pool=mix(vec3(.268,.534,.564),vec3(.997,.967,.858),.126+.582*white+.264*foam);
	}
	ALBEDO=pool*mix(vec3(1.),vec3(.704,.612,.738),dusk);
}
