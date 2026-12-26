shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;
varying float weight;
void vertex(){
    weight=INSTANCE_CUSTOM.x;
}
void fragment(){
    // Each oriented patch follows the rendered triangle below its hoof.
    // A smooth, bounded falloff keeps the edges invisible on sparse grass.
    vec2 q=UV*2.-1.;
    float h=clamp(1.-dot(q,q),0.,1.);
    ALBEDO=vec3(.0018,.0016,.0014);
    ALPHA=weight*h*h*(.611+.389*h);
}
