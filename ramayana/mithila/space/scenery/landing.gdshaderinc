// One set of ground stones beneath the company, the ship and its steps.
// Red and green carry site lighting. Blue contains the inlaid radial work
// and the margins of the gardens, all sampled in the same world space.
uniform bool landing = false;

// At the invitation camera a single atlas texel spans several pixels.
// Evaluate the folded petals on the near floor to keep their gold edges
// continuous. Farther away, the mipmapped motif in the site map takes over.
vec3 landing_leaf(vec3 tile,vec3 paint,float r,float phi,float width,vec3 band){
	float t=clamp((r-band.x)/(band.y-band.x),.0,1.);
	float phase=2.*fract(phi*band.z+.5)-1.;
	float reach=.931*sqrt(clamp(4.*t*(1.-t),.0,1.))*(1.-.26*t);
	float across=r*3.141593/band.z;
	float side=across*phase;
	float edge=abs(side)-reach*across;
	edge=max(edge,max(band.x-r,r-band.y));
	vec3 gold=vec3(.923,.597,.207);
	float spine=1.-smoothstep(.007,.021+width,abs(side));
	vec3 petal=mix(paint*.783,paint,smoothstep(-width,width,side));
	petal=mix(petal,vec3(1.,.828,.403),spine*.714);
	float rim=smoothstep(-.047-width,-.012+width,edge);
	return mix(tile,mix(petal,gold,rim),1.-smoothstep(.0,.028+width,edge));
}

vec3 landing_lotus(vec2 p,float r,float width){
	float phi=atan(p.x+.00001,p.y)/6.2831853;
	vec3 jade=vec3(.093,.226,.217);
	vec3 brick=vec3(.616,.18,.113);
	vec3 pale=vec3(.902,.752,.498);
	vec3 gold=vec3(.931,.645,.229);
	vec3 ink=landing_leaf(jade,pale,r,phi,width,vec3(1.026,2.154,18.));
	ink=landing_leaf(ink,brick,r,phi+.04167,width,vec3(.412,1.437,12.));
	ink=landing_leaf(ink,pale,r,phi,width,vec3(.231,.799,9.));
	ink=mix(ink,gold,1.-smoothstep(.17,.256+width,r));
	ink=mix(ink,brick,smoothstep(2.152,2.216+width,r));
	float rings=min(min(abs(r-.257),abs(r-2.171)),min(abs(r-2.395),abs(r-2.519)));
	ink=mix(ink,gold,1.-smoothstep(.021,.046+width,rings));
	ink=mix(ink,jade,smoothstep(2.571,2.599+width,r));
	return ink;
}

vec3 landing_floor(vec2 p,vec3 ground,vec3 grit,vec3 grain,float design,vec3 eye){
	vec2 cell=p*vec2(1.227,1.713);
	cell.x+=.5*mod(floor(cell.y),2.);
	float salt=block_hash(floor(cell));
	vec2 tile=fract(cell+.021*(grit.r-.41))-.5;
	vec2 edges=(.5-abs(tile))*vec2(.815,.584);
	float width=clamp(length(fwidth(p))*.361,.002,.097);
	float joint=min(edges.x,edges.y);
	float separation=1.-smoothstep(.003,.013+width,joint);
	float wear=1.-smoothstep(.023,.097,width);
	float slope=sign(edges.x<edges.y?tile.x:-tile.y);
	float chip=1.-smoothstep(.014,.036+width,joint);
	vec3 pale=vec3(.763,.594,.407);
	vec3 slate=vec3(.258,.227,.216);
	vec3 clay=vec3(.614,.271,.179);
	vec3 teal=vec3(.116,.269,.258);
	vec3 limestone=mix(slate,pale,smoothstep(.126,.239,design));
	limestone=mix(limestone,clay,smoothstep(.417,.509,design));
	limestone=mix(limestone,teal,smoothstep(.539,.701,design));
	float brass=smoothstep(.786,.914,design);
	vec3 material=mix(limestone,vec3(1.,.723,.297),brass);
	vec2 local=p-vec2(.0,3.673);
	float radius=length(local);
	if(radius<2.834 && width<.052){
		float close=(1.-smoothstep(.02,.051,width))*(1.-smoothstep(2.766,2.766+width,radius));
		material=mix(material,landing_lotus(local,radius,width),close);
		brass=mix(brass,.816,close);
	}
	material*=.668+.213*grit.r+.291*grain.g+.161*salt;
	material*=1.-wear*(.373*separation+.123*slope*chip)*(1.-.789*brass);
	float sheen=pow(1.-max(.0,eye.y),3.);
	material+=vec3(.128,.161,.223)*sheen+vec3(.12,.087,.031)*brass;
	vec2 margin=abs(p)-vec2(14.47,17.133);
	float apron=1.-smoothstep(.0,.547,max(margin.x,margin.y)+.343*(grit.g-.5));
	float paved=smoothstep(.014,.063,design);
	return mix(ground,material,apron*paved);
}
