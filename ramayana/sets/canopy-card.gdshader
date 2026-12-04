shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
uniform sampler2D views : source_color, filter_linear_mipmap, repeat_disable;
varying vec2 cell;
varying float distance_fade;

void vertex(){
    vec3 centre=MODEL_MATRIX[3].xyz;
    vec3 toward=normalize(vec3(CAMERA_POSITION_WORLD.x-centre.x,0.,CAMERA_POSITION_WORLD.z-centre.z));
    vec3 side=vec3(toward.z,0.,-toward.x);
    float scale=length(MODEL_MATRIX[0].xyz);
    float theta=atan(dot(toward,normalize(MODEL_MATRIX[0].xyz)),dot(toward,normalize(MODEL_MATRIX[2].xyz)));
    float view=mod(floor(theta*1.2732395+.5),8.);
    cell=vec2(mod(view,4.),floor(view*.25));
    float wind=sin(centre.x*.41+centre.z*.29+TIME*1.5)*.008;
    vec3 point=centre+scale*(side*(VERTEX.x+wind*max(0.,VERTEX.y)) + vec3(0.,VERTEX.y,0.));
    POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(point,1.);
    distance_fade=smoothstep(19.,68.,distance(CAMERA_POSITION_WORLD,centre));
}
void fragment(){
    vec2 uv=(cell+clamp(UV,.002,.998))*vec2(.25,.5);
    vec4 tree=texture(views,uv);
    if(tree.a<.34)discard;
    ALBEDO=mix(tree.rgb,vec3(.33,.43,.38),distance_fade*.18);
}
