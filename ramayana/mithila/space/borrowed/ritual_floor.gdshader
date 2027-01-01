shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled,depth_draw_never;
uniform sampler2D stone : source_color,filter_linear_mipmap,repeat_enable;
uniform bool firepit=false;

void fragment(){
	vec2 p=UV*2.-1.;
	float d=length(p);
	vec3 rock=texture(stone,UV*4.821).rgb;
	float grain=texture(stone,UV*1.772).g;
	float edge=d+.161*grain+.119*rock.g;
	if(firepit){
		float r=d*3.4;
		vec3 ash=mix(vec3(.089,.054,.058),vec3(.486,.397,.292),rock.g);
		float wear=.17*grain+.044*rock.r;
		float band=abs(r+wear-2.054);
		float line=min(band,abs(band-.13));
		float aa=fwidth(r);
		float rim=(1.-smoothstep(.012,.026+aa,line))*smoothstep(.085,.284,rock.r);
		float phi=atan(p.y,p.x+.00001);
		float petal=abs(2.27+.171*abs(sin(phi*8.))-r-wear);
		rim+=.63*(1.-smoothstep(.014,.029+aa,petal));
		ash=mix(ash,vec3(.881,.749,.534),clamp(.591*rim,.0,1.));
		float wick=.78+.06*sin(TIME*11.)+.039*sin(TIME*17.2);
		vec2 dish=abs(p*3.4);
		float bowl=distance(vec2(max(dish.x,dish.y),min(dish.x,dish.y)),vec2(1.413,0.));
		float near=1.-smoothstep(.063,.347,bowl);
		ALBEDO=(ash+vec3(.466,.161,.047)*wick*exp(-.54*r*r))*(1.-near*.74);
		ALPHA=.92*(1.-smoothstep(.68,1.,edge));
	}else{
		ALBEDO=mix(vec3(.046,.036,.039),vec3(.217,.169,.108),rock.g);
		ALPHA=.861*(1.-smoothstep(.31,1.,edge));
	}
}
