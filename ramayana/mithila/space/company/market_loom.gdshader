shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform vec3 dye : source_color;
uniform vec3 border : source_color;
uniform int cut;
uniform int pattern;
uniform bool pilgrim;
uniform bool bearer;

varying vec3 local;
varying vec3 position;

void vertex() {
	local = VERTEX;
	// The parade meshes take large reductions at the sleeve and stole.
	// Leave a little ease over the upper arm and the shoulder seam.
	if (cut==0) {
		float sleeve = 1.-smoothstep(-2.565,-2.438,UV.y);
		VERTEX += NORMAL * sleeve * .007;
	} else if (cut==3) {
		float shoulder = smoothstep(1.29,1.49,VERTEX.y);
		VERTEX.y += .008*shoulder;
	} else if (cut==1) {
		// Keep the hem clear of the ankles and let the pleats broaden.
		float width=1.+.088*(1.-smoothstep(.18,.88,VERTEX.y));
		VERTEX.xz*=width;
	}
	position = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}

float line(float d, float centre, float radius, float aa) {
	return 1.-smoothstep(radius-aa,radius+aa,abs(d-centre));
}

// A flower, a lozenge, a cross of small seeds and a paired leaf. The
// average thread colour replaces individual stitches below pixel scale.
float block(vec2 tile) {
	float aa = clamp(.53*length(fwidth(tile)),.005,.44);
	tile.x += .5*mod(floor(tile.y),2.);
	vec2 p = abs(fract(tile)-.5);
	float r = length(p);
	float stamp;
	if (pattern==0) {
		float petals = length(p.yx - vec2(.114,.114));
		stamp = max(line(petals,.071,.028,aa),line(r,.0,.043,aa));
	} else if (pattern==1) {
		stamp = max(line(p.x+p.y,.237,.033,aa),line(r,.0,.065,aa));
	} else if (pattern==2) {
		stamp = max(line(length(p-vec2(.116,.0)),.0,.048,aa),line(length(p-vec2(.0,.116)),.0,.048,aa));
	} else {
		float leaf = length((p-vec2(.084,.128))*vec2(1.52,.72));
		stamp = max(line(leaf,.065,.024,aa),line(r,.0,.039,aa));
	}
	return mix(stamp,.056,smoothstep(.065,.291,aa));
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	if (dot(n,v)<0.) n=-n;
	vec3 base = dye;
	vec3 lining = border;
	vec2 chart = UV;
	float edge = 1.;
	float density = .77;
	float gilt = 0.;
	bool plain = pilgrim || cut==2;
	bool turban = cut>=5 && cut<=7;
	if (cut==0) {
		base=border;
		lining=dye;
		chart*=vec2(11.7,10.5);
		density=.31;
	} else if (cut==1) {
		if (UV.y>.65) {
			float weft=(UV.y-.656)*2.92;
			chart=vec2(weft*4.,UV.x*25.);
			edge=min(weft,1.-weft);
		} else {
			chart=vec2(UV.x*22.,UV.y*17.);
			edge=(UV.y-.008)*2.43;
		}
	} else if (cut==2) {
		base=bearer ? vec3(.909,.782,.574) : border;
		lining=dye;
		chart*=vec2(8.,7.);
		edge=UV.y*1.76;
		density=.26;
	} else if (cut==3 || cut==4) {
		chart=(cut==3 ? UV.yx : UV)*vec2(2.7,16.);
		edge=min(chart.x,2.7-chart.x)/2.7;
		density=pilgrim ? .16 : .61;
	} else if (turban) {
		vec2 folded=vec2(local.x+.39*local.z,local.y-.214*local.x+.054*local.z);
		chart=folded*35.;
		base*=cut==6 ? .68 : .93;
		float tie=abs(fract(folded.y*18.+.39)-.5);
		float aa=clamp(.58*fwidth(folded.y)*18.,.006,.16);
		base=mix(base,border,.67*line(tie,.0,.056,aa));
		gilt=.94*line(tie,.078,.014,aa);
		density=.43;
		if (cut==7) gilt=.91;
	} else if (cut==8) {
		chart=(local.xy+local.z*vec2(.5,.37))*9.5;
		density=.29;
	} else if(cut==11) {
		chart=UV*vec2(11.,3.);
		edge=min(UV.y,1.-UV.y)*.47;
		density=.84;
	} else {
		chart*=vec2(29.,1.06);
		float across=clamp((UV.y-.11)/.7,.0,1.);
		float wire=abs(across-.5);
		float aa=clamp(.58*fwidth(wire),.012,.29);
		gilt=.13+.76*line(wire,.393,.068,aa);
		gilt+=.66*line(wire,.092+.076*sin(UV.x*179.),.066,aa);
		base=border*.65;
		density=.12;
	}
	vec2 thread = chart*vec2(29.,33.);
	vec2 fade = 1.-smoothstep(vec2(.23),vec2(.56),fwidth(thread));
	vec2 rib=sin(thread*6.283185)*fade;
	float weave=dot(rib,vec2(.049,.061));
	float printed=block(chart)*density;
	// Two lines of zari around a narrow band of contrasting resist dye.
	float aa=clamp(.57*fwidth(edge),.0004,.112);
	float band=1.-smoothstep(.146-aa,.146+aa,edge);
	float cord=line(edge,.014,.0075,aa)+line(edge,.129,.006,aa)+line(edge,.156,.0029,aa);
	float scroll=.071+.029*sin(chart.x*7.8);
	if(cut!=2 && cut!=11 && !(cut==1 && UV.y<.65))scroll=.071+.029*sin(chart.y*6.283185);
	float leaf=line(edge,scroll,.007,aa)+line(edge,.142-scroll,.007,aa);
	float chain=line(edge,.071,.01,aa)*smoothstep(.4,.74,abs(scroll-.071)*35.);
	float brocade=clamp(cord+.76*leaf+.63*chain+band*.071,.0,1.);
	gilt=max(gilt,max(printed,brocade));
	base=mix(base,lining,.81*band);
	vec3 key=normalize(vec3(.59,.74,.51));
	vec3 back=normalize(vec3(-.73,.38,-.49));
	float soft=smoothstep(-.49,.99,dot(n,key));
	float wrap=smoothstep(-.45,1.,dot(n,normalize(vec3(-.83,.04,.52))));
	float side=max(.0,dot(n,back));
	float rim=pow(1.-clamp(dot(n,v),.0,1.),2.6);
	float sheen=pow(max(.0,dot(n,normalize(key+v))),14.);
	float specular=pow(max(.0,dot(n,normalize(vec3(.43,.86,.84)))),43.);
	float low=.74+.26*smoothstep(.0,1.34,position.y);
	vec3 light=vec3(.24,.261,.32)+vec3(.99,.87,.75)*soft+vec3(.13,.17,.20)*wrap;
	float fibres=fract(52.982*fract(dot(floor(chart*93.),vec2(.0671,.00583))))-.5;
	float speckle=mix(.094,.021,smoothstep(.49,2.8,length(fwidth(chart))*93.));
	vec3 cloth=base*light*(1.+weave+speckle*fibres);
	vec3 warm=vec3(.99,.724,.443);
	cloth+=warm*(.075*sheen+.061*side+.164*rim*side)*(plain ? .48 : 1.);
	cloth+=vec3(.061,.052,.057)*rim;
	vec3 gold=mix(vec3(.49,.238,.099),vec3(.929,.75,.419),.72*soft+.1*weave);
	gold=gold*light+warm*(.41*sheen+.54*specular+.176*side);
	ALBEDO=mix(cloth,gold,clamp(gilt,.0,1.))*low;
}
