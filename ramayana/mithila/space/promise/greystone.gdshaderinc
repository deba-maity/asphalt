// Weathered rock in local metres. The moss, frost line and seams carry
// across the ridges and the smaller rocks at their feet.
float strata_grain(vec2 p){
	vec2 cell=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	vec4 id=dot(cell,vec2(.1837,.2271))+vec4(.0,.1837,.2271,.4108);
	vec4 k=fract(id)*17.17;
	vec4 seed=fract(k*(k+13.79)*(k+9.13));
	return mix(mix(seed.x,seed.y,f.x),mix(seed.z,seed.w,f.x),f.y);
}

vec3 greystone(sampler2D grit,vec3 rock,vec3 n,vec3 pigment,float frost,float lip){
	// Offset each layer along the split rather than repeating a flat band.
	vec2 wall=vec2(.792*rock.x+.638*rock.z,rock.y+.149*rock.z);
	vec2 slab=vec2(-.657*rock.x+.798*rock.z,rock.y-.216*rock.x);
	float chip=strata_grain((wall+.319*slab)*vec2(1.976,1.738));
	float shear=strata_grain((slab-.611*wall)*vec2(1.524,2.71)+chip*.347);
	vec2 bed=(wall-.387*slab)*vec2(.139,.38);
	vec2 grain_uv=rock.xz*.546+wall*.178;
	float gravel=texture(grit,bed+.024*chip).g-.436;
	float grit_b=texture(grit,grain_uv+shear*.017).g-.436;
	float pebbles=texture(grit,rock.xz*.724+slab*.739).g-.436;
	float driftline=strata_grain(bed*vec2(3.471,.917));
	float line=.527*gravel+.364*grit_b+.311*(chip-.5)+.179*(shear-.5)+.284*(driftline-.5);
	float fissure=1.-smoothstep(.019,.073,abs(line+.183*grit_b));
	float face=clamp(.961+line*1.113+.387*(chip-.5)+.784*gravel+.919*grit_b,
		.519,1.481)+1.996*pebbles;
	float rock_face=clamp(n.y+.891*line+.917*gravel,.0,1.);
	float moss=smoothstep(.321,.931,rock_face+.138*driftline)*smoothstep(.116,.691,lip);
	vec3 rock_tone=pigment*(face-.184*fissure);
	vec3 plant=mix(vec3(.173,.221,.131),vec3(.476,.511,.254),smoothstep(-.14,.291,line));
	vec3 rock_frost=mix(vec3(.291,.424,.573),vec3(.824,.916,.987),.063+.627*rock_face+.417*line);
	float drift=frost*smoothstep(.123,.484,line+lip*.387-.106*fissure);
	return mix(rock_tone,mix(plant,rock_frost,drift)*(.933+1.471*pebbles+.713*grit_b),moss);
}
