shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D rock_pigment : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D current_map : filter_linear_mipmap, repeat_enable;
uniform float wet = 0.;
uniform float season = 0.;
uniform bool chips = false;
varying vec3 creek_site;
varying vec3 creek_normal;
varying float tide;
varying float shade;

void vertex() {
    vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    creek_site = p + vec3(1540.,-88.,-20.);
    creek_normal = normalize(MODEL_NORMAL_MATRIX*NORMAL);
    // Each boulder receives its own local water plane. The water mark
    // remains level across pools and inclines down each small drop.
    tide = creek_site.y - INSTANCE_CUSTOM.r + dot(p.xz-MODEL_MATRIX[3].xz,INSTANCE_CUSTOM.gb);
    shade = INSTANCE_CUSTOM.a;
}

void fragment() {
    vec2 site = creek_site.xz+creek_site.y*vec2(.431,-.711);
    float grit = texture(current_map,site*.718).b;
    float fleck = texture(current_map,site*2.36).b;
    float h = tide+.057*(grit-.5)+.039*(fleck-.5);
    float dark = 1.-smoothstep(.018,.122+.089*grit,h);
    float line = 1.-smoothstep(-.012,.021,h);
    float submerged = 1.-smoothstep(-.057,.006,tide);
    vec3 pigment;
    if (chips) {
        float striation = dot(creek_site,vec3(-6.72,61.726,13.953))+.91*grit+.69*fleck;
        float quartz = smoothstep(.693,.987,sin(striation))*.175;
        vec3 base = mix(vec3(.111,.107,.093),vec3(.274,.209,.162),shade);
        base=mix(base,vec3(.113,.135,.126),smoothstep(.723,.966,shade));
        vec3 face=normalize(creek_normal);
        vec2 trace = site*.821+vec2(-.139,.266)*shade;
        vec3 sand = texture(rock_pigment,trace).rgb;
        float deep = smoothstep(.082,.859,face.y);
        float grain = .317 + .694*sand.g + .318*fleck + .202*grit;
        pigment = base*(grain+quartz)*(.516+.392*deep);
        vec3 n=texture(rock_normal,trace).rgb;
        vec3 bump=vec3(n.x-.5,0.,n.y-.5)*.894;
        NORMAL=normalize(mat3(VIEW_MATRIX)*normalize(face+bump-face*dot(face,bump)));
    } else {
        pigment = texture(rock_pigment,UV).rgb * (.723+.477*shade);
        NORMAL_MAP=texture(rock_normal,UV).rgb;
        NORMAL_MAP_DEPTH=.878;
    }
    float film = mix(dark,1.,wet*.599);
    vec3 algae=mix(vec3(.619,.749,.382),vec3(.786,.665,.337),season*.376);
    pigment *= mix(vec3(1.),algae,dark*.571*smoothstep(.119,.877,grit));
    ALBEDO = pigment*(1.-.376*film-.093*line);
    ROUGHNESS = .863-.496*film-.096*line+.157*submerged+.065*(grit-.5);
    SPECULAR = (.186+.158*film+.089*line-.193*submerged)*(chips?.716:1.);
    AO=.874+.119*fleck;
}

