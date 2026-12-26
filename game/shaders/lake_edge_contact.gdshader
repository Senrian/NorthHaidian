shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

// Soft contact at the waterline. Shallow draft gives the lower side of the
// floating leaves a visible dark lip even in overcast weather.
void vertex() {
    vec2 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz+vec2(978.,1980.);
    VERTEX.xz+=vec2(cos(dot(p,vec2(1.73,2.08))+TIME*1.87),
                     sin(dot(p,vec2(-3.71,1.04))+TIME*2.67))*.004;
}
void fragment() {
    float radius=length(UV);
    float a=1.-smoothstep(.76,1.09,radius);
    float cut=smoothstep(.0,.11,abs(UV.y)-.072*UV.x);
    a*=mix(.6,1.,cut);
    ALBEDO=vec3(.004,.014,.011);
    ALPHA=.488*a*(1.-smoothstep(6.,14.,length(VERTEX)));
}

