// Granite and laterite set in a wheel. Reuse the earth, grit, scattered
// leaves and moving shadows of the surrounding forest at every distance.
vec3 hillcourt(vec2 point,vec3 floor_color,vec3 earth,vec3 grit,vec3 leaves,vec3 tint){
	float r=length(point);
	float edge=1.-smoothstep(5.24,6.81,r+.96*(grit.r-.519)+.46*(earth.g-.452));
	float roll=atan(point.y,point.x+.00007)*.15915494;
	float grit_light=dot(grit,vec3(.29,.642,.117))-.412;
	float clay=dot(earth,vec3(.372,.493,.135))-.451;
	float grain=clay*.761+grit_light*.643;
	float bend=.034*clay+.071*grit_light;
	float radial=r+bend;
	float pixel=clamp(.641*length(fwidth(point)),.002,.117);
	float layer=floor(radial*1.927+.5);
	float n=6.+6.*min(10.,layer);
	float turn=roll*n+.482*layer;
	float grout=abs(fract(turn+.32*grain)-.5)*6.283185*max(.38,r)/n;
	float seam=abs(fract(radial*1.927)-.5)*.519;
	float gap=min(seam,grout);
	float line=1.-smoothstep(.004,.011+pixel,gap);
	float aa=1.-smoothstep(.047,.131,pixel);
	float relief=(1.-smoothstep(.016,.047+pixel,gap))*aa;
	vec3 colour=tint*vec3(.88,.829,.753);
	vec3 red=vec3(.547,.219,.107);
	vec3 green=vec3(.121,.281,.231);
	vec3 quartz=vec3(.943,.744,.511);
	float band=min(abs(radial-4.231)-.183,abs(radial-3.61)-.072);
	float inner=1.-smoothstep(.0,.011+pixel,band);
	colour=mix(colour,mix(red,green,step(4.,r)),inner*.877);
	float spoke=abs(fract(roll*24.)-.5);
	float petal=abs(radial-3.901)+spoke*1.476;
	float leaf=1.-smoothstep(.347,.374+pixel,petal);
	float small=abs(radial-.871)+abs(fract(roll*12.)-.5)*.74;
	float core=1.-smoothstep(.211,.247+pixel,small);
	float stripe=abs(abs(radial-3.96)-.541);
	float gold=1.-smoothstep(.017,.032+pixel,stripe);
	float inlay=max(gold,max(leaf,core));
	float wear=smoothstep(-.287,.083,grain+.063*sin(13.*point.x+7.*point.y));
	colour=mix(colour,mix(quartz,red,.423*core),inlay*wear);
	float chiseled=smoothstep(.151,.716,r)*(1.-smoothstep(4.71,5.386,radial));
	float tiling=sin(dot(floor(vec2(turn+.5,layer)),vec2(12.712,11.421)))*.044;
	colour*=.967+grain+.082*clay+chiseled*(tiling-.447*line*aa+.084*relief);
	colour*=mix(vec3(1.),leaves,.127+.364*smoothstep(4.46,6.19,r));
	return mix(floor_color,colour,edge);
}
