shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D hills : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 riverbed;
void vertex() {
    riverbed=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment() {
    vec2 p=riverbed.xz;
    float a=sin(p.y*4.2+p.x*.70+TIME*.96+.7*sin(p.x*.85));
    float b=sin(p.y*8.3-p.x*1.8-TIME*.81);
    float c=cos(p.x*3.9+p.y*.62+TIME*.55);
    vec3 n=normalize(vec3(.018*c+.012*b,1.0,.049*a+.016*b));
    vec3 eye=normalize(CAMERA_POSITION_WORLD-riverbed);
    vec3 reflected=reflect(-eye,n);
    float angle=atan(reflected.x,reflected.z)/6.2831853;
    float panel=fract(angle)*3.0;
    float u=mod(floor(panel),2.0)<1.0?fract(panel):1.0-fract(panel);
    float v=clamp((.287-reflected.y)/.475,.012,.988);
    vec3 sky=texture(hills,vec2(u,v)).rgb;
    float shore=-4.88+.48*sin(p.y*.29)+.18*cos(p.y*.74);
    float shoal=smoothstep(shore-3.0,shore-.36,p.x);
    vec3 water=mix(vec3(.105,.305,.306),vec3(.31,.44,.32),shoal);
    float glaze=.22+.56*pow(1.0-max(0.0,dot(eye,n)),2.8);
    float glint=smoothstep(.80,.99,a*.54+b*.32+c*.14);
    ALBEDO=mix(water,sky*vec3(.86,.97,.96),glaze)+vec3(.074,.092,.085)*glint;
}
