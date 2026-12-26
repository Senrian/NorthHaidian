shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;

// A single opaque shader for the ground-layer scans and the three micro meshes.
// The pivot is expressed in the units of each source scan, before instancing.
uniform sampler2D diffuse_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_map : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D opacity_map : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D moss_map : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 pivot;
uniform float size_y = 1.;
uniform float reach = 22.;
uniform float rain = 0.;
uniform float autumn = 0.;
uniform int kind = 0;
const int LOG = 0;
const int MOSS_ROCK = 1;
const int TWIG = 2;
const int SHALE = 3;
const int GRASS = 4;
const int FERN = 5;
const int CHIP = 6;
const int LEAF = 7;
const int BRACKET = 8;

varying vec4 variation;
varying vec3 pos;
varying float crown;
varying float d;
varying float facing_up;

void vertex() {
    variation = INSTANCE_CUSTOM;
    vec3 base = (MODEL_MATRIX * vec4(pivot, 1.)).xyz;
    d = distance(base,CAMERA_POSITION_WORLD);
    float fade = 1. - smoothstep(.71*reach,reach,d);
    crown = clamp((VERTEX.y-pivot.y) / size_y,0.,1.);
    if (kind == CHIP) {
        VERTEX.y *= .81+.27*variation.y;
        VERTEX.x += VERTEX.z*(variation.z-.5)*.36;
    }
    // The leaf's central rib stays grounded, with a slight lift in gusts.
    if (kind == LEAF) {
        VERTEX.y *= .5 + variation.y + (.10+.26*rain)*sin(2.6*TIME+variation.z*51.);
        VERTEX.x += VERTEX.z*VERTEX.z*(variation.z-.5)*.62;
    }
    VERTEX = pivot + fade*(VERTEX-pivot);
    pos = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    if (kind==GRASS || kind==FERN) {
        float drift = sin(TIME*1.67 + pos.x*.49 + pos.z*.88)
                 +.43*sin(TIME*3.12 + pos.x*1.12 - pos.z*.57);
        vec2 offset = vec2(.88,.41)*drift*fade*crown*crown*(.022+rain*.019);
        VERTEX.x += dot(offset,MODEL_MATRIX[0].xz)/max(.018,dot(MODEL_MATRIX[0].xyz,MODEL_MATRIX[0].xyz));
        VERTEX.z += dot(offset,MODEL_MATRIX[2].xz)/max(.018,dot(MODEL_MATRIX[2].xyz,MODEL_MATRIX[2].xyz));
    }
    facing_up = normalize(MODEL_NORMAL_MATRIX*NORMAL).y;
}

void fragment() {
    if (!FRONT_FACING) NORMAL = -NORMAL;
    float grain = variation.y;
    float seed = variation.z;
    float dull = .86;
    float gloss = .185;
    vec3 base;
    if (kind==LEAF) {
        // Slender rolled oak leaves. UV.x runs across the midrib, UV.y along.
        vec2 uv=UV;
        float s=abs(uv.x*2.-1.);
        float v=uv.y-s*.107;
        float rib=1.-smoothstep(.009,.054,s);
        float vein=1.-smoothstep(.005,.057,abs(fract(v*10.+.1*grain)-.5));
        float speck=texture(diffuse_map,vec2(seed*6.,grain*3.)+uv*.123).g;
        float gold=clamp(seed*.78+autumn*.44-.16*rain,0.,1.);
        base=mix(vec3(.085,.039,.012),vec3(.292,.141,.031),smoothstep(.05,.64,gold));
        base=mix(base,vec3(.491,.257,.037),smoothstep(.67,1.,gold));
        base=mix(base,vec3(.117,.110,.027),.43*step(grain,.29)*(1.-autumn));
        base*=.69+.29*s+.21*vein+.41*rib+.97*speck;
        base*=.67+.33*smoothstep(-.12,.18,uv.y);
        dull=.88;
        BACKLIGHT=base*.14;
    } else if (kind==BRACKET) {
        // Narrow concentric growth bands with a pale pore surface underneath.
        float t=UV.y;
        float w=t+.014*sin(27.*UV.x+grain*3.)+.016*sin(18.*UV.x+seed*13.);
        float rings=.5+.5*cos(42.*w+4.*sin(11.*w)+seed*6.);
        float fuzz=texture(diffuse_map,UV*.133+vec2(seed,grain)).r;
        base=mix(vec3(.115,.056,.021),vec3(.361,.183,.056),rings);
        base=mix(base,vec3(.64,.51,.325),smoothstep(.894,.985,w));
        if(t<0.)base=vec3(.38,.281,.163);
        base*=(.87+fuzz)*(.49+.51*abs(t));
        dull=.91;
    } else {
        vec2 uv=UV;
        if (kind==CHIP)uv=uv*.29+vec2(grain,seed)*3.21;
        base=texture(diffuse_map,uv).rgb;
        NORMAL_MAP=texture(normal_map,uv).rgb;
        NORMAL_MAP_DEPTH=.78;
        dull=kind==CHIP?.89:clamp(texture(rough_map,uv).g,.58,.97);
        if (kind==GRASS || kind==FERN) {
            if(texture(opacity_map,UV).r<mix(.495,.218,smoothstep(3.,22.,d)))discard;
            NORMAL_MAP_DEPTH=.32;
            float dry=clamp(.08+.22*grain+autumn*(.37+.25*seed),0.,1.);
            float lightness=dot(base,vec3(.225,.695,.08));
            base=mix(base,lightness*vec3(1.41,.983,.41),dry);
            base*=vec3(.89+grain*.24,1.,.83);
            base*=.42+.74*sqrt(crown);
            vec3 sky=(VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz;
            NORMAL=normalize(mix(NORMAL,sky,.41));
            BACKLIGHT=base*(.12+.22*crown);
            dull=.91;
        } else {
            if (kind==LOG || kind==MOSS_ROCK) {
                // Damp bark catches moss in sheltered upward-facing pockets.
                vec2 p=pos.xz+pos.y*vec2(.28,-.41);
                vec3 tuft=texture(moss_map,p*1.307).rgb;
                float mottling=texture(moss_map,p*.267).g;
                float cap=clamp(.57*facing_up+.28*seed+.88*mottling+.83*tuft.g,0.,1.);
                float moss=smoothstep(.74,1.,cap)*(kind==LOG?.78:.35);
                base=mix(base,tuft*vec3(.64,.77,.333),moss);
                dull=mix(dull,.96,moss);
                base*=.61+.43*smoothstep(.0,.56,crown);
                AO=.63+.37*smoothstep(.0,.34,crown);
                AO_LIGHT_AFFECT=.24;
            } else if (kind==CHIP || kind==SHALE) {
                base*=mix(vec3(.69,.69,.67),vec3(1.04,.864,.739),seed);
                base*=.66+.34*crown;
            } else {
                base*=mix(.62,1.03,sqrt(crown));
            }
        }
    }
    float damp=rain*(.72+.28*seed);
    ALBEDO=base*variation.x*(1.-.26*damp);
    ROUGHNESS=clamp(dull-.225*damp,.33,.99);
    SPECULAR=gloss+.131*damp;
}
