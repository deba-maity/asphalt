shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

// Use the same portrait, folded hands and eyelid displacements as the
// townspeople on the coronation road. Their sleeping poses share a mat.
uniform sampler2D portrait : source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D cloth : source_color,filter_linear_mipmap,repeat_enable;
uniform bool blanket=false;
uniform vec3 dye=vec3(.6,.4,.32);
uniform float clock=0.;
uniform vec3 visitor;
uniform float commotion=0.;
varying vec3 base;
varying vec3 collar;
varying flat float kind;
varying vec2 yarn;

void vertex(){
	vec3 p=VERTEX;
	vec3 axis=NORMAL;
	float id=INSTANCE_CUSTOM.a;
	float t=clock+id*35.723;
	float distance_sq=dot(visitor-MODEL_MATRIX[3].xyz,visitor-MODEL_MATRIX[3].xyz);
	float hear=1.-smoothstep(1.,26.,distance_sq);
	float notice=clamp(hear*commotion+.33*hear,.0,1.);
	float shift=smoothstep(.65,1.,sin(t*.673))*.32+notice*.81;
	float breath=(.005+.007*id)*sin(t*(1.29+.51*id));
	kind=floor(COLOR.a*8.+.5);
	vec3 colour=COLOR.rgb;
	collar=vec3(.0);
	if(blanket){
		if(kind==4.)colour*=INSTANCE_CUSTOM.rgb;
		yarn=VERTEX.xz;
		float chest=1.-smoothstep(.0,.562,abs(p.z+.412));
		float wave=1.-smoothstep(.0,.419,abs(p.x));
		float leg=1.-smoothstep(.0,.707,abs(p.z-.367));
		p.y+=chest*wave*(breath+.02*notice)+leg*.038*id*wave;
		p.x+=sin(19.*id)*.066*leg+.074*shift*chest*wave;
		p.y+=.067*shift*chest*wave;
	}else{
		UV-=round(UV/16.)*16.;
		yarn=UV;
		collar=vec3(CUSTOM0.w,CUSTOM1.w,CUSTOM2.w);
		float turn=sin(43.*id)*.43+.24*shift+.033*sin(t*.869);
		float upper=smoothstep(1.363,1.57,p.y);
		float a=upper*turn;
		mat2 about=mat2(vec2(cos(a),-sin(a)),vec2(sin(a),cos(a)));
		vec2 bytes=floor(UV2/65536.);
		float lid=bytes.x+256.*bytes.y;
		vec3 offset=vec3(mod(lid,16.)-8.,mod(floor(lid/16.),128.)-64.,floor(lid/2048.)-16.);
		p+=offset*(1.-.64*notice)/vec3(3450.,4700.,2400.);
		p.xz=about*p.xz;
		axis.xz=about*axis.xz;
		p=vec3(p.x,.253+p.z,.825-p.y);
		axis=vec3(axis.x,axis.z,-axis.y);
		if(p.z>-.609){
			p.x=clamp(p.x,-.298,.298);
			p.y=clamp(p.y,.077,.143);
		}
		p.y+=upper*.112*shift+breath*upper*.64;
		p.x+=upper*.074*shift;
		if(kind>=5.)colour*=dye;
	}
	VERTEX=p;
	vec3 n=normalize(MODEL_NORMAL_MATRIX*axis);
	vec3 light=normalize(vec3(-.3,.7,.26));
	float lit=smoothstep(-.74,.93,dot(n,light));
	vec3 fire=vec3(.372,.193,.083)*(.89+.11*sin(clock*4.39))*smoothstep(.02,.5,id);
	base=colour*(vec3(.298,.304,.446)+vec3(.49,.433,.342)*lit+fire)*(.63+.37*smoothstep(.03,.29,p.y));
}

void fragment(){
	vec3 c=base;
	if(blanket){
		vec2 uv=yarn*vec2(.89,1.24);
		c*=.776+.489*texture(cloth,uv).r;
	}else if(kind==1.){
		vec3 skin=texture(portrait,UV).rgb;
		c*=mix(vec3(collar.g,collar.b,collar.b*.654),skin,collar.r);
	}
	ALBEDO=c;
}