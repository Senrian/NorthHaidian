shader_type spatial;
render_mode specular_schlick_ggx, cull_disabled;

uniform vec3 heart : source_color = vec3(.46,.23,.105);
uniform int axis = 0;
uniform float polish = .51;
varying vec3 wood;

float hash(vec2 q) {
    vec3 p = fract(q.xyx*vec3(.13787,.1031,.11369));
    p += dot(p, p.yzx + 19.19);
    return fract((p.x + p.y)*p.z);
}

float fb(vec2 q) {
    vec2 c = floor(q);
    vec2 a = fract(q);
    a = a*a*(3.-2.*a);
    return mix(mix(hash(c),hash(c+vec2(1.,0.)),a.x),mix(hash(c+vec2(0.,1.)),hash(c+vec2(1.,1.)),a.x),a.y);
}

void vertex() {
    wood = axis == 0 ? VERTEX.xyz : (axis == 1 ? VERTEX.yzx : VERTEX.zxy);
}

void fragment() {
    // Cross-cut pores, wide spring growth and the darker end of each ring.
    float width = max(length(dFdx(wood)),length(dFdy(wood)));
    vec2 q = vec2(wood.x,wood.y+.754*wood.z);
    float drift = fb(q*vec2(1.37,4.6));
    float grain = q.y + .024*drift + .009*sin(q.x*3.8+6.*q.y);
    float ring = sin(grain*193. + 4.8*drift);
    float streak = fb(vec2(wood.x*5.2,grain*149.));
    float pores = fb(vec2(wood.x*22.,grain*818.))-.5;
    float soft = 1.-smoothstep(.002,.014,width);
    float fibre = (.36*(streak-.5)-.23*pow(.5+.5*ring,4.))*soft;
    fibre += .24*pores*(1.-smoothstep(.0008,.006,width));
    float aged = .83+.32*drift+.15*fb(q*vec2(.63,21.2));
    ALBEDO = heart*(aged+fibre);
    SPECULAR = .34;
    ROUGHNESS = clamp(polish+.16*(.48-streak)*soft+.16*pores*soft,.25,.93);
}
