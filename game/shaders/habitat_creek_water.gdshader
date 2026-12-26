shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_burley, specular_schlick_ggx;

// u = transverse distance in metres, v = accumulated travel time. Texture
// features therefore slow down across a pool, compress and stretch over a sill.
// RG stores a paired surface gradient, B suspended foam, A a caustic web.
uniform sampler2D current_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wet = 0.;
uniform float season = 0.;
uniform vec4 rings[4];
varying vec3 creek_site;
varying vec3 creek_normal;
varying vec4 optics;

void vertex() {
    creek_site = VERTEX;
    creek_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
    optics = COLOR;
}

void fragment() {
    float depth = optics.r;
    if (depth < .007) discard;
    float rapid = optics.g;
    float speed = 2. * optics.b;
    float t = TIME * (1. + .09 * wet);
    vec2 side = normalize(UV2);
    vec2 along = vec2(side.y, -side.x);
    float lateral = UV.x + .023 * sin(UV.y * 3.24 + UV.x * 4.87 - t * 2.92);
    vec2 drift = vec2(lateral * 1.16, (UV.y - t) * .951);
    vec4 flow = texture(current_map, drift);
    vec2 sheet = vec2(UV.x*.586 + .17, UV.y*.617 - t*.416);
    vec4 swell = texture(current_map, sheet + flow.rg*.019);
    vec4 fleck = texture(current_map, vec2(UV.x*2.14+.579, (UV.y-t*1.077)*2.44) + (swell.rg-.5)*.061);
    vec2 wrinkling = (flow.rg-.5)*.746 + (swell.rg-.5)*.788 + (fleck.rg-.5)*.339;
    float energy = .157 + speed*.149 + rapid*.54 + .138*wet;
    // A low ridge holds its ground upstream of an exposed rock.
    float curl = .156 * sin(UV.y*31. + flow.r*1.27 - t*2.95) * optics.a;
    vec2 disturbance = (side*wrinkling.x + along*wrinkling.y)*energy + along*curl;
    float spray = 0.;
    if (rings[0].w>0.) {
        for(int k=0; k<4; k++) {
            vec4 event_data = rings[k];
            vec2 v = creek_site.xz - event_data.xy - along*event_data.z*.157;
            float r = length(v);
            float phase = r - event_data.z*.593;
            float live = event_data.w*(1.-smoothstep(.026,.921,event_data.z));
            float envelope = (1.-smoothstep(.04,.165,abs(phase)))*live;
            disturbance += v/max(.001,r) * envelope*.237 * sin(phase*57.);
            spray += envelope*(1.-smoothstep(.0,.219,event_data.z));
        }
    }
    vec3 normal_water = normalize(creek_normal + vec3(disturbance.x,0.,disturbance.y));
    NORMAL = normalize(mat3(VIEW_MATRIX) * normal_water);
    float incidence = 1. - max(.0, dot(NORMAL, VIEW));
    float reflection = incidence*incidence*incidence*incidence;
    float bright = smoothstep(.32,.92,flow.b*.691+fleck.b*.344+swell.b*.103);
    float ivory = .32*flow.a + .235*fleck.a + .61*bright + .095*swell.b;
    float froth = smoothstep(.173,.586,rapid*(ivory+.049)+.223*optics.a*bright+spray*.584);
    vec3 pool = mix(vec3(.056,.124,.114), vec3(.033,.09,.093), depth);
    pool=mix(pool,vec3(.126,.17,.118),season*.33);
    pool=mix(pool,vec3(.147,.212,.252),reflection*.763+.182*swell.b);
    vec3 foam_color=mix(vec3(.465,.565,.557),vec3(.848,.893,.867),bright);
    ALBEDO = mix(pool, foam_color, froth);
    float shine = .105 + .097*rapid + .036*flow.b;
    ROUGHNESS = mix(shine,.462,froth);
    SPECULAR = mix(.567,.251,froth);
    float amount = .116 + .189*depth + .493*reflection + .143*rapid;
    ALPHA = mix(amount,.891,froth)*smoothstep(.003,.147,depth);
}

