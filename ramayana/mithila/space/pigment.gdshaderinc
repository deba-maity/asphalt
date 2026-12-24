#include "res://mithila/space/promise/lamplight.gdshaderinc"
#include "res://mithila/space/promise/air.gdshaderinc"
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec4 dye : source_color = vec4(1.0);
uniform float relief_strength = 0.0;
uniform float burnished = 0.0;
uniform float skin = 0.0;
uniform float vertex_dye = 0.0;
uniform bool stitched=false;
uniform bool timber=false;
uniform vec2 tile = vec2(1.0);
uniform vec2 offset = vec2(0.0);
varying vec3 daylight_color;
varying vec3 metal_light;
varying vec3 light_direction;
varying vec4 aerial;
void vertex() {
    vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
    vec3 sun=normalize(vec3(-0.364,0.743,0.561));
    vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    vec3 eye=normalize(CAMERA_POSITION_WORLD-world);
    aerial=vec4(0.);
    if(timber){
        float scatter=pow(max(0.,dot(-eye,sun)),5.);
        float mist=woodland_fog(distance(CAMERA_POSITION_WORLD,world),world.y);
        aerial=vec4(woodland_light(min(1.,sunset*1.256),scatter),mist);
    }
    float ndl=dot(n,sun);
    float key=smoothstep(-0.39,0.89,ndl);
    vec3 shade=mix(vec3(0.64,0.62,0.62),vec3(0.84,0.87,0.89),n.y*0.5+0.5);
    float edge=1.0-clamp(dot(n,eye),0.0,1.0);
    float rim=edge*edge*edge*smoothstep(-0.12,0.52,ndl);
    daylight_color=mix(shade,vec3(1.13,1.06,0.96),key)*(1.0-.06*edge*edge*edge*edge)+vec3(rim*.057);
    daylight_color+=skin*(vec3(.090,.038,.018)*(1.0-abs(2.0*key-1.0))+vec3(.16,.13,.10)*max(0.0,dot(n,eye)));
    float glint=pow(max(0.0,dot(n,normalize(sun+eye))),18.0);
    metal_light=burnished*(glint*vec3(.27,.21,.11)+rim*vec3(.09,.07,.035));
    // The chased ribs are part of the leather case and follow its
    // skeleton. A negative V on this material selects the metalwork.
    if(stitched && UV.y<-.5){
        float bounce=clamp(.5+.5*dot(n,normalize(eye+vec3(-.6,.42,.31))),0.,1.);
        vec3 cast=vec3(.97,.681,.273);
        if(UV.y< -1.5)cast=vec3(.077,.568,.427);
        if(UV.y< -2.5)cast=vec3(.831,.122,.066);
        if(UV.y< -3.5)cast=vec3(.695,.351,.127);
        daylight_color=cast*(.54+.25*key+.33*bounce);
        float flash=pow(bounce,29.);
        metal_light=vec3(1.,.844,.561)*(.39*glint+.284*flash+.139*edge);
    }
    if(sunset>.001){
        daylight_color=mix(daylight_color,vec3(.978,.964,1.014),sunset*.52)*lit_at_dusk(world,n,eye,TIME,burnished);
        metal_light*=vec3(1.17,.88,.56);
    }
    light_direction=vec3(dot(normalize(MODEL_NORMAL_MATRIX*TANGENT),sun),dot(normalize(MODEL_NORMAL_MATRIX*BINORMAL),sun),0.);
}
void fragment() {
    vec2 uv=UV*tile+offset;
    vec3 base=texture(pigment,uv).rgb*dye.rgb*mix(vec3(1.0),COLOR.rgb,vertex_dye);
    if(stitched && UV.y<-.5)base=vec3(1.);
    if(stitched && UV.y>7.) {
        // Rolled shoulder edges and two rows of hand stitching. Filter
        // the dashes out before the stitch period drops below two pixels.
        float u=(uv.x-.008)/.481;
        float fold=min(u,1.-u);
        float width=clamp(fwidth(u),.003,.40);
        float along=uv.y*33.+u*1.74;
        float visibility=1.-smoothstep(.138,.516,fwidth(along));
        float puncture=abs(fract(along)-.5);
        float seam=1.-smoothstep(.0,.028+width,abs(fold-.157));
        float edging=1.-smoothstep(.004,.019+width,abs(fold-.063));
        float stamp=1.-smoothstep(.0,.027+width,abs(fold-.252));
        float wear=.068+.026*cos(along*.37);
        float silk=mix(.281,.746*(1.-smoothstep(.154,.38,puncture)),visibility);
        vec3 thread=vec3(.813,.526,.228)*(.884+.14*daylight_color.r);
        base*=vec3(1.18,1.29,1.19)*(.963+wear-smoothstep(.0,.92,stamp)*.19);
        base=mix(base,thread,.48*edging+silk*seam);
    }
    if(timber) {
        vec2 map=uv*vec2(3.27,1.67);
        map.x+=.049*sin(uv.y*9.7)+.009*sin(uv.y*31.);
        vec3 grain=texture(pigment,map).rgb;
        float slope=texture(pigment,map+vec2(.002,.0)).g-texture(pigment,map-vec2(.002,.0)).g;
        float fade=1.-smoothstep(.004,.059,length(fwidth(map)));
        float ripple=clamp(.76+1.061*grain.g-.686*slope*light_direction.x,.71,1.46);
        vec3 colour=mix(base*vec3(.924,.985,1.097),base*ripple,fade);
        base=colour+vec3(.056,.041,.023)*smoothstep(.176,.464,grain.r)*fade;
    }
    float fine_light=1.0;
    if (relief_strength>.001) {
        vec2 bump=(texture(relief,uv).rg*2.0-1.0)*relief_strength;
        fine_light+=.30*dot(bump,light_direction.xy);
    }
    ALBEDO=base*daylight_color*fine_light*(1.0+.055*skin)+metal_light;
    if(timber)ALBEDO=mix(ALBEDO,aerial.rgb,aerial.a);
}
