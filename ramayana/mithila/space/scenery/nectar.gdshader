shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

uniform bool spent=false;
varying vec3 wax;
varying vec3 pool;
varying vec3 local;

void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-p);
	vec3 sun=normalize(vec3(-.364,.743,.561));
	float rim=1.-abs(dot(n,eye));
	float sheen=pow(max(.0,dot(n,normalize(sun+eye))),33.);
	float wet=step(.2,COLOR.a);
	// Sun can reach a thin layer of honey through the back of the comb.
	float light=.774+.296*dot(sun,n)+.344*max(.0,-dot(sun,n));
	wax=COLOR.rgb*light+vec3(.108,.052,.027)*rim;
	pool=vec3(1.,.652,.163)*(.626*sheen+.172*rim*rim+.166)*wet;
	if(spent){
		float value=dot(wax,vec3(.249,.588,.163));
		wax=vec3(.889,.729,.518)*value*(.743-.394*wet);
		pool=vec3(.0);
	}
	local=VERTEX;
}

void fragment(){
	float flow=sin(local.x*199.+local.y*163.+TIME*1.773);
	ALBEDO=wax+pool*(.936+.189*flow);
}
