shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never;
uniform float density = .44;
void fragment(){
    vec2 p=(UV-.5)*2.;
    float v=dot(p,p);
    ALBEDO=vec3(.018,.009,.005);
    ALPHA=density*pow(max(0.,1.-v),2.);
}
