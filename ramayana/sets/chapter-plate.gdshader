shader_type canvas_item;
render_mode unshaded;

uniform vec3 camera_x = vec3(1.,0.,0.);
uniform vec3 camera_y = vec3(0.,1.,0.);
uniform vec3 camera_back = vec3(0.,0.,1.);
uniform vec3 eye = vec3(0.,1.52,0.);
uniform vec3 capture_eye = vec3(0.,1.52,0.);
uniform vec2 capture_back = vec2(0.,1.);
uniform vec2 aperture = vec2(.64,.36);
// Principal point and focal lengths in the photograph's normalized coordinates.
uniform vec4 photograph_framing = vec4(.5,.455,.422,.750);

void fragment() {
    vec2 screen = (UV*2.-1.)*aperture;
    vec3 ray = camera_x*screen.x - camera_y*screen.y - camera_back;
    // The photographed road and the walkers share a floor. Above its vanishing
    // line the projection stays on the distant riverbank and skyline.
    float metres = min(72.,eye.y/max(.0001,-ray.y));
    vec3 point = eye + ray*metres - capture_eye;
    vec2 capture_right = vec2(capture_back.y,-capture_back.x);
    vec2 photo = photograph_framing.xy + photograph_framing.zw*vec2(dot(point.xz,capture_right),-point.y)/max(.05,-dot(point.xz,capture_back));
    COLOR = texture(TEXTURE,clamp(photo,vec2(.0015),vec2(.9985)));
}
