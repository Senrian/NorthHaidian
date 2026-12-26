shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// The bank and loose pebbles use the same wet line. The first UV follows
// the dry/wet profile, while the second is height relative to the lake.
uniform sampler2D gravel : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D litter : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D litter_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float rain = 0.;
varying vec3 p;
varying vec3 nw;

void vertex() {
    p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz+vec3(978.,-.102,1980.);
    nw=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
float hash21(vec2 a) {
    vec3 x=fract(a.xyx*vec3(.1031,.1137,.1377));
    x+=dot(x,x.yxz+19.19);
    return fract((x.x+x.z)*x.y);
}
float fleck(vec2 p0) {
    vec2 i=floor(p0);
    vec2 f=fract(p0);
    f=f*f*(3.-2.*f);
    return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),f.x),
               mix(hash21(i+vec2(0.,1.)),hash21(i+1.),f.x),f.y);
}
void fragment() {
    float stone=step(.5,COLOR.a);
    vec2 uv=p.xz+vec2(.71,-.43)*p.y*stone;
    float pattern=fleck(uv*1.8)*.57+fleck(uv*6.5)*.32+fleck(uv*18.)*.11;
    vec2 grit=uv*mix(.72,1.46,stone);
    vec2 mud=mat2(vec2(.8,.6),vec2(-.6,.8))*uv*.469;
    vec3 aggregate=texture(gravel,grit).rgb;
    vec3 n=texture(gravel_n,grit).rgb;
    float wetline=UV.x+.28*(pattern-.5)+.084*(aggregate.g-.4);
    float wet=smoothstep(.34,.96,wetline);
    float rim=(1.-smoothstep(.001,.019,p.y))*smoothstep(.49,.9,wetline);
    vec3 tint=COLOR.rgb;
    if (stone<.5) {
        float stones=smoothstep(.24,.685,pattern+UV.x*.43-.259);
        vec3 soil=texture(litter,mud).rgb*vec3(1.02,1.064,1.1);
        tint=mix(soil,aggregate*vec3(.423,.369,.305),stones);
        n=mix(texture(litter_n,mud).rgb,n,stones);
        tint*=mix(vec3(.76,.87,.635),vec3(.974,.934,.862),smoothstep(.0,.264,wetline));
        tint*=.76+.49*pattern;
    } else {
        tint*=tint;
        float mica=fleck(uv*133.)-.5;
        float stratum=sin(dot(p,vec3(62.,231.,24.))+2.2*pattern+mica*.67);
        tint*=(.784+aggregate.g*.58+.153*mica)*(1.+.237*smoothstep(.819,.98,stratum));
        wet*=1.-smoothstep(.041,.162,p.y);
        tint*=mix(.64,1.05,smoothstep(-.016,.063,p.y));
    }
    float damp=mix(wet,1.,rain*.77);
    // detail normals are projected onto the X/Z plane like the textures
    vec2 slope=(n.xy*2.-1.)*mix(.702,.226,stone)*(1.-.34*damp);
    vec3 axis=normalize(nw);
    vec3 h=vec3(slope.x,0.,slope.y);
    vec3 perturbed=normalize(axis+h-axis*dot(h,axis));
    NORMAL=normalize(mat3(VIEW_MATRIX)*perturbed);
    ALBEDO=tint*(1.-.394*damp-.143*rim);
    AO=.815+.154*pattern;
    ROUGHNESS=clamp(.948-.19*stone-.491*damp-.119*rim+(.19*pattern-.088),.168,.978);
    SPECULAR=.192+.219*damp+.062*rim;
}

