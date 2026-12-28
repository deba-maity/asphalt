// All points and normals are in the same world space as the actor marks.
// A shared flame frequency affects the floor, silk, portraits and metal.
uniform float sunset = 0.0;
uniform bool wedding_fire = false;
#include "res://mithila/space/kosala/chamber.gdshaderinc"
float flutter(float t) {
	return 1.0 + sin(t*8.731)*.052 + sin(t*13.01+.5)*.03 + sin(t*2.315+1.91)*.057;
}
vec3 lit_at_dusk(vec3 at,vec3 n,vec3 towards_eye,float t,float gloss){
	if(chamber_lights.w>.0)return silk_light(at,n,towards_eye,t,gloss,sunset);
	vec3 ray;
	float flux;
	if(wedding_fire){
		ray=vec3(.045*sin(t*4.11),.786+.055*sin(t*5.12),-1.25)-at;
		flux=2.46;
	} else {
		// Nearest wick on either side of the processional streets.
		vec2 local=mod(at.xz+vec2(11.,12.),vec2(22.,24.))-vec2(11.,12.);
		vec2 wick=sign(local)*vec2(3.,6.);
		ray=vec3(wick.x-local.x,1.31-at.y,wick.y-local.y);
		flux=1.38;
	}
	float dist2=dot(ray,ray);
	vec3 l=ray*inversesqrt(max(.001,dist2));
	float atten=flux/(1.14+dist2);
	float wrap=smoothstep(-.49,.79,dot(n,l));
	vec3 back=normalize(vec3(-.77,.35,-.54));
	float rim=pow(1.-clamp(dot(n,towards_eye),0.,1.),2.)*smoothstep(-.5,.6,dot(n,back));
	float highlight=pow(clamp(dot(n,normalize(towards_eye+l)),0.,1.),11.);
	vec3 sky=mix(vec3(.504,.503,.609),vec3(.68,.67,.813),n.y*.5+.5);
	sky+=vec3(.259,.148,.086)*max(0.,dot(n,back)) + vec3(.48,.255,.121)*rim;
	float bounce= .22 + .79*wrap + highlight*(.205+gloss*.85);
	vec3 light=sky+vec3(1.24,.697,.27)*(bounce*atten*flutter(t));
	if(wedding_fire){
		vec3 opening=normalize(vec3(.31,.633,.713));
		float incident=max(.0,dot(opening,n));
		vec3 half_ray=normalize(opening+towards_eye);
		float reflection=pow(max(.0,dot(half_ray,n)),18.)*gloss;
		light*=vec3(.895,.932,.96);
		light+=vec3(.118,.185,.362)*(.22+.73*incident+.58*reflection);
	}
	return mix(vec3(1.),light,sunset);
}
