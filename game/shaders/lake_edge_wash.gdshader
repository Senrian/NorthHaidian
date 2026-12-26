shader_type spatial;
render_mode cull_disabled, depth_draw_never, blend_mix;

// A few centimetres of submerged shingle can be seen through the shallow
// water. Its outer edge breaks up in the surface ripples before it disappears.
uniform sampler2D gravel : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float rain=0.;
varying vec2 p;
void vertex() {
    p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz+vec2(978.,1980.);
}
void fragment() {
    float t=TIME*(1.+rain*.217);
    vec2 phase=vec2(dot(p,vec2(6.17,8.44))+t*1.93,dot(p,vec2(-14.17,2.52))+t*2.98);
    vec2 crest=sin(phase)+.471*sin(phase*2.07+t*.419);
    vec2 coords=p*.737+.0092*crest;
    vec3 bed=texture(gravel,coords).rgb;
    vec2 grain=texture(gravel_n,coords).xy*2.-1.;
    float glint=sin(dot(p,vec2(77.,54.))+.55*crest.y+t*6.01);
    float d=max(0.,UV.x+.029*crest.x+.018*crest.y+.058*(bed.g-.42));
    float sediment=1.-smoothstep(.0,.724+UV.y,d+.024*glint);
    float lip=1.-smoothstep(.0,.053,d);
    float meniscus=smoothstep(.72,1.,glint)*lip;
    float near_view=1.-smoothstep(17.,36.,length(VERTEX));
    vec3 tint=mix(vec3(.147,.163,.095),vec3(.195,.233,.118),UV.y);
    ALBEDO=bed*tint*(1.-.38*lip)+vec3(.184,.237,.178)*meniscus;
    ROUGHNESS=.217-.078*lip;
    SPECULAR=.456;
    vec2 slope=.037*grain+.06*crest+.038*lip*glint;
    NORMAL=normalize(mat3(VIEW_MATRIX)*vec3(slope.x,1.,slope.y));
    ALPHA=near_view*(.396*sediment+.233*lip);
}

