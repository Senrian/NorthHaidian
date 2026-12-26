shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float storm_clock;
uniform vec3 tint : source_color = vec3(.7,.78,.85);
varying vec3 drop;

void vertex() {
    drop = vec3((storm_clock - INSTANCE_CUSTOM.x) / (.32 + .22 * INSTANCE_CUSTOM.y),
                INSTANCE_CUSTOM.y, INSTANCE_CUSTOM.z);
}

void fragment() {
    float life = clamp(drop.x, 0., 1.);
    vec2 q = UV - .5;
    float r = length(q);
    float wave = r - .42 * sqrt(life);
    float aa = clamp(fwidth(r), .009, .05);
    float ring = 1. - smoothstep(.009, .015 + aa, abs(wave));
    float inner = 1. - smoothstep(.006, .01 + aa, abs(wave + .092));
    float arc = dot(q,vec2(19.,32.)) + drop.y * 28.;
    float variation = smoothstep(-.65,.72,.41+.61*sin(arc)+.48*sin(dot(q,vec2(64.,-92.))+drop.y*46.));
    float splash = (1. - smoothstep(0.,.089,r)) * (1. - smoothstep(0.,.21,life));
    ALBEDO = tint;
    ALPHA = drop.z * (1.-life) * ((ring + .4 * inner) * variation * .38 + .62 * splash);
}
