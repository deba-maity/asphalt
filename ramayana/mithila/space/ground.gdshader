shader_type spatial;
render_mode unshaded;
#include "res://mithila/space/promise/lamplight.gdshaderinc"
uniform sampler2D cloth_and_stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D ground_light : filter_linear_mipmap, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D silhouette_map : filter_linear, repeat_disable, hint_default_black;
uniform bool use_silhouette = false;
uniform bool meadow = false;
uniform mat4 light_view;
uniform float shadow_width = 10.0;
varying vec3 court_point;
varying vec2 courtyard_map;
varying vec2 shadow_uv;
uniform vec4 rama_feet;
uniform vec4 sita_feet;
// Contact and penumbra from the fire. A foot in the swing phase contributes
// less than a foot actually bearing weight on the inlay.
uniform vec4 contact;
float contact_shade(vec2 point,vec2 sole,float strength){
	vec2 v=sole-vec2(0.,-1.25);
	vec2 dir=v*inversesqrt(max(.0001,dot(v,v)));
	vec2 offset=point-sole;
	float along=dot(offset,dir);
	float across=dot(offset,vec2(-dir.y,dir.x));
	float blurred=.125+max(along,0.)*.31;
	float shade=(1.-smoothstep(.014,blurred,abs(across)))*(1.-smoothstep(.03,1.22,along))*smoothstep(-.103,.12,along);
	float grounded=1.-smoothstep(.0005,.031,dot(offset,offset));
	return (.39*grounded+.41*shade)*strength;
}
void vertex() {
    vec4 world = MODEL_MATRIX * vec4(VERTEX, 1.0);
    court_point=world.xyz;
    courtyard_map = world.xz / 48.0 + vec2(0.5);
    vec3 projected = (light_view * world).xyz;
    shadow_uv = vec2(projected.x,-projected.y) / shadow_width + vec2(0.5);
}
void fragment() {
    vec3 shadow = texture(ground_light, courtyard_map).rgb;
    vec3 daylight = mix(vec3(1.0), vec3(0.52, 0.62, 0.74), shadow.r);
    vec3 reflected_light = mix(vec3(1.0), vec3(0.76, 0.77, 0.79), shadow.g);
    vec3 pigment = texture(cloth_and_stone, UV).rgb * tint.rgb * COLOR.rgb * reflected_light;
    ALBEDO = pigment * daylight;
    if(meadow) {
        float grass=texture(cloth_and_stone,UV*2.705).g;
        float tone=smoothstep(.25,.565,.487*grass+.583*texture(cloth_and_stone,UV).g);
        vec3 pasture=mix(vec3(.213,.244,.143),vec3(.461,.493,.261),tone);
        ALBEDO=mix(vec3(.27,.294,.22),daylight*reflected_light*pasture,.88);
        float air=smoothstep(7.9,32.,distance(court_point,CAMERA_POSITION_WORLD));
        ALBEDO=mix(ALBEDO,vec3(.649,.705,.674),.379*air);
    }
    if(sunset>.001) {
        vec2 hearth=court_point.xz+vec2(0.,1.25);
        float d=dot(hearth,hearth);
        float light=.97/(.78+.45*d);
        vec2 foot=abs(court_point.xz-vec2(0.,-1.25))-vec2(4.58,0.);
        float audience=1.-smoothstep(.05,.97,abs(foot.x));
        audience*=1.-smoothstep(2.6,3.83,foot.y);
        // The canopy blocks daylight but the fire is inside it. Only the
        // blue visibility field attenuates the flicker behind its pillars.
        vec3 firelight = vec3(1.46,.69,.21)*flutter(TIME)*light;
        if (wedding_fire) {
            vec3 sky = mix(daylight,vec3(.857,.893,.969),.53);
            vec3 warm = firelight*(1.-.873*shadow.b);
            ALBEDO = mix(ALBEDO,pigment*(vec3(.48,.505,.662)*sky+warm),sunset);
        } else {
            ALBEDO*=mix(vec3(1.),vec3(.48,.505,.662)+firelight,sunset);
        }
        ALBEDO*=1.-.20*audience;
        if(wedding_fire && d<1.18){
            // Warm bounce on the exposed stone falls away behind the steps.
            vec2 to_base=abs(hearth)-vec2(.552);
            float edge=length(max(to_base,vec2(0.)));
            float shelter=1.-smoothstep(.0,.27,edge);
            float seam=1.-smoothstep(.0,.052,edge);
            ALBEDO*=vec3(1.)-vec3(.146,.175,.133)*shelter-vec3(.221,.228,.185)*seam;
        }
        if(d<12.0){
            float r=contact_shade(court_point.xz,rama_feet.xy,contact.x);
            r+=contact_shade(court_point.xz,rama_feet.zw,contact.y);
            float s=contact_shade(court_point.xz,sita_feet.xy,contact.z);
            s+=contact_shade(court_point.xz,sita_feet.zw,contact.w);
            ALBEDO*=mix(vec3(1.),vec3(.286,.336,.493),min(.79,r+s));
        }
    }
    if (use_silhouette && all(greaterThan(shadow_uv,vec2(0.005))) && all(lessThan(shadow_uv,vec2(0.995)))) {
        vec2 texel=1.0/vec2(textureSize(silhouette_map,0));
        float people=texture(silhouette_map,shadow_uv).r*0.40;
        people+=texture(silhouette_map,shadow_uv+texel*vec2(1.1,.35)).r*.15;
        people+=texture(silhouette_map,shadow_uv+texel*vec2(-1.1,-.35)).r*.15;
        people+=texture(silhouette_map,shadow_uv+texel*vec2(.35,-1.1)).r*.15;
        people+=texture(silhouette_map,shadow_uv+texel*vec2(-.35,1.1)).r*.15;
        ALBEDO*=mix(vec3(1.0),vec3(.55,.61,.69),people);
    }
}
