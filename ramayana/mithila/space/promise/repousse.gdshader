shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float evening=0.;
varying vec3 tint;
varying vec3 refl;
varying float streak;
varying float leaf;
void vertex(){
	vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 sun=normalize(vec3(-.364,.743,.561));
	vec3 eye=normalize(CAMERA_POSITION_WORLD-w);
	if(dot(eye,n)<0.)n=-n;
	vec3 mirror=reflect(-eye,n);
	float top=smoothstep(-.23,.73,mirror.y);
	float vein=pow(max(.0,1.-abs(mirror.y-.2)),5.);
	float sunspot=pow(max(.0,dot(normalize(eye+sun),n)),27.);
	float key=smoothstep(-.51,.86,dot(n,sun));
	float lit=.31+.311*key+.41*top+.25*vein;
	vec3 metal=vec3(.894,.563,.213);
	float wet=1.-smoothstep(.073,.32,w.y);
	tint=metal*lit*COLOR.r*COLOR.g*(1.-.42*wet);
	refl=vec3(.892,.71,.446)*(.29*vein+.571*sunspot)+top*vec3(.067,.114,.17);
	streak=length(w-CAMERA_POSITION_WORLD);
	leaf=COLOR.b;
}
void fragment(){
	float band=1.-smoothstep(.0,.117,abs(UV.y-.5));
	float engrave=smoothstep(.73,.97,sin(UV.x*100.53+6.4*sin(6.28*UV.y)));
	float edge=1.-smoothstep(.0,.106,abs(UV.x-.5));
	float lattice=leaf>.5?edge:-engrave*band;
	vec3 brass=tint*(1.+.421*lattice*(1.-smoothstep(13.,27.,streak)))+refl;
	ALBEDO=mix(brass,vec3(.762,.736,.636),.52*smoothstep(17.,51.,streak))*mix(vec3(1.),vec3(.629,.618,.78),evening);
}
