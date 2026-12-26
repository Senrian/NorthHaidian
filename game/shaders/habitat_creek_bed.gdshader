shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// The soil and fine shingle use the same geographic UVs. In the channel
// UV.y is the signed distance to the fitted water surface. On the old
// footpath this value is deliberately above the highest wet mark.
uniform sampler2D humus : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D humus_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D shingles : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D shingles_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D clover : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D clover_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D current_map : filter_linear_mipmap, repeat_enable;
uniform float wet = 0.;
uniform float season = 0.;
varying vec3 creek_site;
varying vec3 creek_normal;

void vertex() {
    creek_site = VERTEX;
    creek_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
    vec2 site = creek_site.xz + creek_site.y*vec2(.329,-.186);
    vec2 turn = mat2(vec2(.6,.8),vec2(-.8,.6))*site;
    float grain = texture(current_map, site*.127).b;
    float patch = texture(current_map, turn*.049).b;
    float fine = texture(current_map, turn*.721).b;
    float h = UV.y+.097*(grain-.5)+.054*(fine-.5);
    float moisture = 1.-smoothstep(.027, .183+.134*patch, h);
    float underwater = 1.-smoothstep(-.045,.006,UV.y);
    float damp = mix(moisture,1.,wet*.631);
    float path = step(1.9,UV.y);
    vec2 gravel_uv = turn*.814+vec2(patch,grain)*.035;
    vec2 soil_uv = site*.591+vec2(grain,patch)*.072;
    vec2 turf_uv = turn*.513+vec2(patch,-grain)*.044;
    vec3 ground = texture(humus,soil_uv).rgb;
    vec3 stone = texture(shingles,gravel_uv).rgb;
    vec3 plant = texture(clover,turf_uv).rgb;
    float moss = smoothstep(.024,.209,h+.313*(patch-.48)+.232*(grain-.47)+.117*(fine-.48))*(1.-underwater);
    moss*=.742+.249*smoothstep(.34,.71,grain);
    float erosion = smoothstep(.224,.813,grain*.564+fine*.353+patch*.224+.417*underwater);
    float edge = smoothstep(.21,.99,abs(UV.x)+.57*(grain-.5));
    moss=mix(moss,.085+.662*edge,path);
    erosion=mix(erosion,.157+.316*(1.-edge),path);
    vec3 stain = mix(vec3(.766,.644,.537),vec3(.526,.719,.418),smoothstep(.423,.861,patch+.28*grain)*damp);
    vec3 mineral = stone*mix(vec3(.383,.327,.247),vec3(.242,.254,.213),patch);
    vec3 dirt = mix(ground*stain,mineral,erosion);
    vec3 tint = mix(vec3(.108,.226,.096),vec3(.264,.337,.127),grain);
    tint = mix(tint,vec3(.481,.313,.135),season*(.268+.498*grain));
    vec3 col = mix(dirt,plant*tint*(.719+.847*patch),moss);
    col *= (.547+.441*grain+.237*fine)*(1.-.397*damp-.084*underwater);
    // The outer 20–35 cm taper into the hill. Use the hill's geographic
    // ground-cover scales so the grain remains continuous across the lip.
    float verge = smoothstep(1.017,1.419,abs(UV.x)+.179*(grain-.5))*(1.-path);
    if (verge>.001) {
        vec2 hill = creek_site.xz+vec2(10.,115.);
        vec2 hill_turn = mat2(vec2(.8,.6),vec2(-.6,.8))*hill;
        vec3 turf = texture(clover,hill*.303).rgb;
        float straw = texture(clover,hill_turn*.681).g;
        vec3 dye = mix(vec3(.149,.304,.133),vec3(.267,.347,.167),patch);
        vec3 dry = turf*dye*(.786+.76*straw);
        dry=mix(dry,ground*vec3(.591,.521,.398),.164+.204*season);
        col=mix(col,dry*(1.-.238*wet),verge*.892);
    }
    if (underwater>.001) {
        // Fine caustics on the bed move with the current and refract in
        // crossing ripples. This only modulates existing light.
        vec4 line1 = texture(current_map,vec2(UV2.x*.733,(UV2.y-TIME*.593)*.946));
        float line2 = texture(current_map,turn*.783-vec2(.051,.094)*TIME+line1.rg*.041).a;
        col *= 1. + .877*underwater*max(.0,line1.a*line2+.174*line1.a-.05);
    }
    vec3 grain_n = mix(texture(humus_n,soil_uv).rgb,texture(shingles_n,gravel_uv).rgb,erosion);
    grain_n=mix(grain_n,texture(clover_n,turf_uv).rgb,moss);
    vec3 face=normalize(creek_normal);
    vec3 bump=vec3(grain_n.x-.5,0.,grain_n.y-.5)*(1.17-.293*damp);
    NORMAL=normalize(mat3(VIEW_MATRIX)*normalize(face+bump-face*dot(face,bump)));
    ALBEDO=col;
    ROUGHNESS=.92-.359*damp-.108*underwater+.069*(fine-.5);
    SPECULAR=.167+.168*damp-.151*underwater;
    AO=.738+.184*grain;
}

