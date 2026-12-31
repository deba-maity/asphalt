shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform int part;
uniform bool jar;
varying vec3 local;

void vertex() {
	local=VERTEX;
	if (part==2) {
		// A coconut tapers at the top. Break the spherical profile and
		// echo the three ridges of the husk in the long fibres below.
		float height=smoothstep(.143,.23,VERTEX.y);
		float theta=atan(VERTEX.z,VERTEX.x+.000001);
		VERTEX.xz*=1.+.047*cos(3.*theta)-.146*height;
		VERTEX.y+=.009*height;
	} else if (part==3) {
		VERTEX.xz*=1.07;
	}
}

float dust(vec2 p) {
	vec3 a=fract(p.xyx*vec3(.1023,.1115,.1081));
	a+=dot(a,a.yzx+15.66);
	return fract((a.x+a.y)*a.z);
}

void fragment() {
	vec3 n=normalize(NORMAL);
	vec3 eye=normalize(VIEW);
	if(dot(n,eye)<.0)n=-n;
	vec3 key=normalize(vec3(.48,.74,.54));
	float sun=smoothstep(-.61,.95,dot(n,key));
	float theta=atan(local.z,local.x+.000001);
	float grain=dust(floor((local.xy+.78*local.z)*1233.))-.5;
	vec3 tint;
	if (part==2) {
		float fibre=theta*135.+.96*sin(local.y*79.+theta*7.);
		float fine=1.-smoothstep(1.,4.,fwidth(fibre));
		float locks=sin(fibre)*fine+.64*sin(theta*31.+local.y*16.);
		float ridge=.11*cos(3.*theta);
		tint=vec3(.431,.217,.094)*(.47+.79*sun)*(.91+.16*locks+ridge+.26*grain);
		tint*=.69+.36*smoothstep(.122,.181,local.y);
	} else if(part==3) {
		float rib=.086*cos(theta*59.+local.y*76.);
		tint=mix(vec3(.094,.204,.072),vec3(.383,.519,.164),sun)*(.98+rib+.06*grain);
	} else {
		// Warm ground, dark wall and open sky reflected on the beaten bowl.
		vec3 sky=reflect(-eye,n);
		float h=sky.y+.091*sky.x+.036*grain;
		float horizon=smoothstep(-.43,-.19,h)*(1.-smoothstep(.05,.26,h));
		float glint=pow(max(.0,dot(sky,key)),38.);
		float window=smoothstep(.79,.996,dot(sky,normalize(vec3(-.682,.12,.71))));
		float rim=pow(1.-clamp(dot(n,eye),.0,1.),2.4);
		vec3 copper=vec3(.663,.257,.091);
		vec3 brass=vec3(.82,.516,.188);
		tint=part==1 ? copper : brass;
		if (part==0 && jar) {
			float engraving=abs(abs(local.y+.003)-.048);
			float chisel=1.-smoothstep(.001,.003+fwidth(engraving),engraving);
			float petals=abs(local.y+.003)-.064-.009*cos(theta*24.);
			float detail=1.-smoothstep(.0008,.002+fwidth(petals),abs(petals));
			tint=mix(tint,copper*.66,max(chisel,detail));
		}
		tint*=.63+.31*sun+.23*smoothstep(.08,.51,h)-.41*horizon+.063*grain;
		tint+=vec3(1.,.83,.57)*(.65*glint+.28*window+.17*rim);
	}
	ALBEDO=tint;
}
