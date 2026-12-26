shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// The islets and loose shale share a waterline, a wet mineral band and
// the same geographic grain. The elevation is relative to Yu Lake.
uniform sampler2D humus : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D humus_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D shingles : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D shingles_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D clover : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D clover_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D canopy : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform float season;
uniform float wet;
varying vec3 at;
varying vec3 world_n;
varying vec4 profile;

float stone_hash(vec2 u){
    vec3 f=fract(u.xyx*vec3(.1791,.1097,.1258));
    f+=dot(f,f.zxy+27.365);
    return fract((f.x+f.z)*f.y);
}
float stratum(vec2 u){
    vec2 cell=floor(u);
    vec2 f=fract(u);
    f=f*f*(3.-2.*f);
    return mix(mix(stone_hash(cell),stone_hash(cell+vec2(1.,0.)),f.x),
               mix(stone_hash(cell+vec2(0.,1.)),stone_hash(cell+vec2(1.)),f.x),f.y);
}

void vertex(){
    at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz+vec3(978.,-.102,1980.);
    world_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
    profile=COLOR.a>.5?vec4(INSTANCE_CUSTOM.rgb,1.):COLOR;
}
void fragment(){
    vec3 face=normalize(world_n);
    vec2 site=at.xz+at.y*vec2(.413,-.726);
    vec2 turn=mat2(vec2(.6,.8),vec2(-.8,.6))*site;
    float large=stratum(turn*.348);
    float chip=stratum(site*1.741);
    float grit=stratum(turn*5.096);
    float grain=.38*large+.35*chip+.27*grit;
    float shelter=texture(canopy,(at.xz+vec2(832.,640.))/vec2(2320.,3098.)).r;
    float rock=step(.5,profile.a);
    vec2 silt_uv=site*.723+turn*.183;
    vec2 earth_uv=turn*.454+vec2(chip,large)*.083;
    vec2 moss_uv=site*.351+vec2(-large,chip)*.128;
    vec3 debris=texture(shingles,silt_uv).rgb;
    vec3 n=texture(shingles_n,silt_uv).rgb;
    float h=at.y+.08*(grit-.5)+.104*(chip-.5);
    float dark=1.-smoothstep(.039,.232+.081*large,h);
    float line=1.-smoothstep(-.012,.037,h);
    vec3 hue;
    if(rock<.5){
        // Tangled roots become litter in deep shade. On the lower face
        // exposed gravel gives way to dark silt or a mat of wet moss.
        vec3 soil=texture(humus,earth_uv).rgb;
        vec3 turf=texture(clover,moss_uv).rgb;
        float stone=smoothstep(.18,.895,profile.g+.624*grain+.18*(1.-face.y)-.361*h);
        float moss=smoothstep(.064,.386,h+.245*(chip-.47)+.264*(grit-.487));
        float green=smoothstep(.135,.753,profile.r+.917*(grain-.467)-.26*shelter);
        moss*=.358+.642*green;
        vec3 tint=mix(vec3(.123,.218,.091),vec3(.243,.314,.114),profile.b);
        tint=mix(tint,vec3(.438,.287,.119),season*(.33+.412*grain));
        vec3 mud=mix(soil*vec3(.67,.589,.459),debris*vec3(.202,.163,.117),stone);
        float algae=smoothstep(.267,.61,chip*.46+grit*.28+profile.r*.41);
        mud*=mix(vec3(.893,.87,.827),vec3(.517,.721,.352),dark*algae);
        // The albedo darkens in cracks even when the sun is in front.
        float pore=texture(shingles,turn*1.713+vec2(moss*.17,grit*.288)).g;
        mud*=.956+.339*pore+.243*(grit-.46);
        vec3 growth=turf*tint*(.782+1.28*texture(clover,turn*.71).g);
        hue=mix(mud,growth,moss);
        hue*=.673+.604*grain;
        n=mix(texture(humus_n,earth_uv).rgb,n,stone);
        n=mix(n,texture(clover_n,moss_uv).rgb,moss);
    }else{
        float fleck=stratum(turn*38.2);
        float seam=sin(dot(at,vec3(5.91,39.64,-7.27))+chip*4.89+grit*1.718+fleck);
        float green=smoothstep(.267,.728,.47*face.y+.574*chip+.231*shelter+.182*grit-.366);
        hue=profile.rgb*(.514+.386*debris.g+.257*fleck+.136*smoothstep(.764,.993,seam));
        hue=mix(hue,hue*vec3(.71,.912,.441),green);
        dark*=1.-smoothstep(.089,.184,at.y);
    }
    float moisture=mix(dark,1.,wet*.713);
    vec3 drv=vec3(n.x-.5,0.,n.y-.5)*mix(1.317,.756,rock)*(1.-.343*moisture);
    NORMAL=normalize(mat3(VIEW_MATRIX)*normalize(face+drv-face*dot(drv,face)));
    ALBEDO=hue*(1.-.465*moisture-.163*line)*(1.-.334*shelter);
    ROUGHNESS=clamp(.912-.089*rock-.386*moisture-.091*line+.086*(grit-.5),.227,.97);
    SPECULAR=.139+.118*moisture+.089*line;
    AO=.824+.149*grain-.084*shelter;
}

