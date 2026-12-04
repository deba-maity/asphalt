shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 limbs[8];
uniform float widths[8];
uniform vec2 foot_l;
uniform vec2 foot_r;
uniform vec2 contact_strength = vec2(1.);
uniform float penumbra = .08;
uniform vec4 footprint_bounds = vec4(-2.15,-2.15,2.15,2.15);
varying vec2 plane;

void vertex() {
    plane = mix(footprint_bounds.xy,footprint_bounds.zw,VERTEX.xz/4.3+vec2(.5));
    VERTEX.xz = plane;
}

float capsule(vec2 p, vec4 segment, float radius) {
    vec2 line = segment.zw-segment.xy;
    float u = clamp(dot(p-segment.xy,line)/max(.00001,dot(line,line)),0.,1.);
    return 1.-smoothstep(radius*.65,radius+penumbra,length(p-segment.xy-u*line));
}

void fragment() {
    float cast = 0.;
    for (int i=0;i<8;i++) cast=max(cast,capsule(plane,limbs[i],widths[i]));
    float a = 1.-smoothstep(.025,.165,length((plane-foot_l)*vec2(1.14,.87)));
    float b = 1.-smoothstep(.025,.165,length((plane-foot_r)*vec2(1.14,.87)));
    ALBEDO=vec3(.073,.078,.095);
    ALPHA=cast*.31 + max(a*contact_strength.x,b*contact_strength.y)*.22;
}
