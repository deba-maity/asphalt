uniform sampler2D canopy_light : hint_default_white, repeat_disable, filter_linear;

// The same surveyed canopy mask lights the floor and the actors above it.
// Project a point down the sun direction to find the patch of forest beneath it.
float canopy_sun(vec3 at) {
    vec2 shade = at.xz + vec2(.35,-.27)*max(0.,at.y);
    return smoothstep(.18,.91,textureLod(canopy_light,(shade+vec2(24.,60.))/vec2(48.,72.),0.).r);
}
