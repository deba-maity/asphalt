shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
void fragment(){
 float facing=abs(dot(NORMAL,VIEW));
 ALBEDO=vec3(1.,.459,.051);
 ALPHA=.591*pow(facing,12.)+.163*pow(facing,3.31);
}
