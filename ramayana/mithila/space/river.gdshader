shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D hills : source_color, filter_linear_mipmap, repeat_enable;
uniform bool channel=false;
varying vec3 riverbed;
void vertex() {
    riverbed=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    if(channel) {
        VERTEX.y+=.012*sin(riverbed.x*1.16-riverbed.z*1.36-TIME*2.)+.006*cos(riverbed.x*.61+riverbed.z*1.7+TIME*1.8);
    }
}
void fragment() {
    vec2 p=riverbed.xz;
    // Currents bend the long wave train. Capillary ripples follow its slope
    // and lose contrast near the horizon rather than aliasing into stripes.
    float swell=sin(dot(p,vec2(.871,.514))+TIME*.753);
    float drift=cos(dot(p,vec2(-.456,1.06))-TIME*.452);
    float a=sin(dot(p,vec2(1.394,3.842))+TIME*1.046+1.63*drift);
    float b=sin(dot(p,vec2(-3.731,6.293))-TIME*1.57+1.90*swell);
    float c=cos(dot(p,vec2(4.33,1.976))+TIME*.714-.87*drift);
    float fine=1.-smoothstep(.024,.105,length(fwidth(p)));
    float curl=sin(dot(p,vec2(9.131,17.96))+2.32*TIME+1.4*c+a);
    float stream=cos(dot(p,vec2(-13.302,12.863))-2.114*TIME+b*1.22+drift);
    vec2 slope=vec2(.017*c-.013*b+.008*swell,.023*a+.019*b+.007*drift);
    slope+=fine*vec2(.009*curl-.008*stream,.009*stream+.013*curl);
    vec3 n=normalize(vec3(slope.x,1.,slope.y));
    vec3 eye=normalize(CAMERA_POSITION_WORLD-riverbed);
    vec3 reflected=reflect(-eye,n);
    float angle=atan(reflected.x,reflected.z)/6.2831853;
    float panel=fract(angle)*3.0;
    float u=mod(floor(panel),2.0)<1.0?fract(panel):1.0-fract(panel);
    float v=clamp((.287-reflected.y)/.475,.012,.988);
    vec3 sky=texture(hills,vec2(u,v),1.36).rgb;
    sky=mix(sky,vec3(.763,.82,.886),.18);
    float shore=-4.88+.48*sin(p.y*.29)+.18*cos(p.y*.74);
    float shoal=smoothstep(shore-3.0,shore-.36,p.x);
    vec3 water=mix(vec3(.105,.305,.306),vec3(.31,.44,.32),shoal);
    float glaze=.22+.56*pow(1.0-clamp(dot(eye,n),0.,1.),2.8);
    float glint=smoothstep(.80,.99,a*.54+b*.32+c*.14);
    float sand=smoothstep(.13,.98,drift*.32+a*.17+swell*.51);
    vec3 shallows=mix(water,vec3(.428,.485,.287),sand*shoal*.51);
    float sheen=smoothstep(.782,1.,.28*curl+.22*stream+.26*a+.24*c)*fine;
    vec3 highlight=vec3(1.,.926,.713)*(.082*glint+.502*sheen);
    float rim=pow(1.-clamp(dot(eye,n),.0,1.),4.);
    ALBEDO=mix(shallows,sky*vec3(.817,.936,.979),min(.86,.064+glaze))+highlight;
    ALBEDO=mix(ALBEDO,vec3(.687,.769,.835),.156*rim);
    if(channel){
        float bank=min(abs(abs(p.y-32.)-8.),min(abs(abs(p.y+7.)-12.),abs(abs(p.y+55.)-7.)));
        float shiver=sin(p.x*6.15+p.y*14.2-3.1*TIME+.43*a);
        float beat=sin(p.y*19.23-p.x*2.04+TIME*3.2+b*1.13);
        float ripple=.5+.5*sin(11.9*bank+.92*c+TIME*3.44);
        float narrow=1.-smoothstep(.08,2.27,bank+.43*a);
        vec3 dyke=mix(vec3(.058,.277,.312),vec3(.206,.479,.451),smoothstep(-.74,.66,a*.52+c*.17));
        dyke=mix(dyke,vec3(.38,.56,.417),narrow*.84);
        float catch_light=smoothstep(.77,.983,beat*.54+shiver*.19+c*.08+a*.18);
        vec3 waterline=mix(dyke,sky*vec3(.922,.991,1.08),glaze);
        float breaking=narrow*smoothstep(.42,1.,ripple)*smoothstep(-.52,.58,shiver+c*.29+beat);
        ALBEDO=waterline+vec3(.075,.109,.12)*glint+vec3(.837,.739,.532)*catch_light+vec3(.295,.333,.265)*breaking;
    }
}
