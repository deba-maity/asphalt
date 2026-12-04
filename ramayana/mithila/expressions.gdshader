shader_type canvas_item;
render_mode unshaded;
uniform sampler2D expression : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 face_region;
uniform float eye_level;
uniform float blink_amount;
uniform float speech_amount;
varying vec4 tint;

// Local rest coordinates are in the same units as the actor's skeleton.
uniform vec2 pelvis;
uniform vec2 neck_rest;
uniform vec2 shoulder_rest;
uniform vec2 elbow_rest;
uniform vec2 wrist_rest;
uniform vec2 finger_rest;
uniform float sleeve;
uniform vec2 chest_shift;
uniform float lean;
uniform vec2 neck;
uniform float nod;
uniform vec2 elbow;
uniform vec2 wrist;
uniform vec3 turns;
uniform float cloth_time;
uniform float breath;

vec2 spin(vec2 p,float a) {
	float c=cos(a),s=sin(a);
	return vec2(c*p.x-s*p.y,s*p.x+c*p.y);
}
float segment_distance(vec2 p,vec2 a,vec2 b) {
	vec2 ray=b-a;
	return length(p-a-ray*clamp(dot(p-a,ray)/dot(ray,ray),0.0,1.0));
}
void vertex() {
	tint=COLOR;
	vec2 p=VERTEX;
	float spine=1.0-smoothstep(pelvis.y-6.0,-18.0,p.y);
	vec2 core=pelvis+spin(p-pelvis,lean)+chest_shift;
	float rib=exp(-pow((p.y-shoulder_rest.y-26.0)/29.0,2.0));
	core.x+=breath*rib*(p.x-pelvis.x)*0.008;
	vec2 posed=mix(p,core,spine);
	float head_weight=1.0-smoothstep(neck_rest.y-9.0,neck_rest.y+12.0,p.y);
	posed=mix(posed,neck+spin(p-neck_rest,nod),head_weight);
	float upper=segment_distance(p,shoulder_rest,elbow_rest);
	float lower=segment_distance(p,elbow_rest,wrist_rest);
	float hand=segment_distance(p,wrist_rest,finger_rest);
	float arm_weight=1.0-smoothstep(sleeve,sleeve+6.5,min(upper,min(lower,hand)));
	float hinge=smoothstep(-9.0,9.0,dot(p-elbow_rest,normalize(elbow_rest-shoulder_rest)));
	float tip=hand<lower+0.01 ? smoothstep(-4.0,4.0,dot(p-wrist_rest,normalize(wrist_rest-elbow_rest))) : 0.0;
	vec2 arm=elbow+spin(p-elbow_rest,mix(turns.x,turns.y,hinge));
	if(tip>0.0) arm=wrist+spin(p-wrist_rest,mix(turns.y,turns.z,tip));
	posed=mix(posed,arm,arm_weight);
	float cloth=smoothstep(pelvis.y+10.0,-44.0,p.y)*(1.0-smoothstep(-40.0,-10.0,p.y));
	posed.x+=cloth*sin(cloth_time+p.y*0.017)*1.8;
	VERTEX=posed;
}
void fragment() {
	vec4 base=texture(TEXTURE,UV);
	vec2 face=(UV-face_region.xy)/face_region.zw;
	if (all(greaterThanEqual(face,vec2(0.0))) && all(lessThanEqual(face,vec2(1.0)))) {
		vec4 drawing=texture(expression,face);
		float amount=face.y<eye_level ? blink_amount : speech_amount;
		base.rgb=mix(base.rgb,drawing.rgb,amount*drawing.a);
		base.a=max(base.a,amount*drawing.a);
	}
	COLOR=base*tint;
}
