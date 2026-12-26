shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform sampler2D wood:source_color,filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain:hint_normal,filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D finish:hint_default_white,filter_linear_mipmap, repeat_enable;
uniform float damp=0.;
uniform float contact=0.;
varying vec2 deck;
varying float exposure;
void vertex() {
    deck=VERTEX.xz*.926;
    exposure=smoothstep(-.014,.156,VERTEX.y);
    // Compensate the cut-plane gradient only on the top. The surveyed
    // flare and buttress of the roots retain their ground contact.
    float cap=smoothstep(.069,.18,VERTEX.y);
    VERTEX.y+=dot(VERTEX.xz,vec2(.245,.171))*cap;
    NORMAL=normalize(NORMAL+vec3(-.245,0.,-.171)*cap*NORMAL.y);
}
void fragment() {
    ALBEDO=texture(wood,UV).rgb*vec3(.892,.899,.871)*(.58+.45*exposure)*(1.-.27*damp);
    NORMAL_MAP=texture(grain,UV).rgb;
    NORMAL_MAP_DEPTH=.813;
    // The guard hairs cast a broad penumbra, with tighter occlusion
    // under each hind paw. Both vanish as the animal leaves the cut.
    vec2 paws=(vec2(deck.x,abs(deck.y))-vec2(.008,.032))*vec2(22.,66.);
    vec2 belly=(deck+vec2(.017,0.))*vec2(12.1,13.);
    float shade=contact*exposure*(.522*exp(-dot(paws,paws))+.277*exp(-dot(belly,belly)));
    ALBEDO*=1.-shade;
    AO=(.61+exposure*.39)*(1.-shade*.5);
    AO_LIGHT_AFFECT=.23;
    ROUGHNESS=clamp(texture(finish,UV).g,.61,.95)-.17*damp;
    SPECULAR=.195;
}
