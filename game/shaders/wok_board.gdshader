shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D timber : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D n_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 at;
varying vec3 n;
float seed(vec2 q) {
    vec3 v=fract(vec3(q.xyx)*vec3(.10311,.11369,.13787));
    v+=dot(v,v.yzx+19.19);
    return fract((v.x+v.y)*v.z);
}
float grain(vec2 p) {
    vec2 v=floor(p),f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(seed(v),seed(v+vec2(1.,.0)),f.x),mix(seed(v+vec2(.0,1.)),seed(v+1.),f.x),f.y);
}
void vertex() {
    at=VERTEX-vec3(-.681,1.011,-1.904);
    n=NORMAL;
}
void fragment() {
    vec2 q=at.xz;
    vec2 plane=abs(n.y)>.63?q:vec2((abs(n.x)>.68?q.y:q.x),at.y);
    vec2 uv=vec2(plane.y,-plane.x)*.827+vec2(.231,.118);
    vec3 wood=texture(timber,uv).rgb*vec3(.772,.588,.383);
    vec2 ridges=texture(n_tex,uv).xy*2.-1.;
    float rough=texture(rough_tex,uv).r;
    float raw=grain(q*16.84);
    float worn=grain(q*46.34);
    float density=grain(q*158.64);
    float dust=grain(q*526.23);
    float crisp=1.-smoothstep(.00093,.0073,max(length(dFdx(q)),length(dFdy(q))));
    float height=.0;
    if(n.y>.6) {
        // Flour remaining after a circular sweep of the dough and three
        // overlapping passes of the rolling pin. The edges catch fine dust.
        float radius=length(q*vec2(1.,.917));
        float spot=radius+.017*(raw-.5)+.009*(worn-.5);
        float edge=1.-smoothstep(.201,.294,spot);
        float band=smoothstep(.123,.193,spot)*edge;
        float scatter=.24*raw+.25*worn+.22*density+.29*dust;
        float sweep=.5+.5*sin(spot*379.+worn*1.36);
        float powder=smoothstep(.312,.721,scatter+.078*sweep)*(.163*edge+band*.417);
        float pin=1.-smoothstep(.178,.21,abs(q.x));
        powder*=1.-.68*pin*(1.-smoothstep(.173,.259,abs(q.y+.013)));
        powder+=.233*band*smoothstep(.59,.781,scatter);
        powder*=.163+.837*crisp;
        float grit=step(.81,dust)*step(.72,worn)*edge;
        vec2 diagonal=mat2(vec2(.735,.678),vec2(-.678,.735))*q;
        float cuts=grain(diagonal*vec2(5.381,496.11));
        float cut=smoothstep(.721,.923,cuts)*crisp*smoothstep(.126,.351,radius);
        float ring=1.-smoothstep(.0,.0014,abs(radius-.189-.008*raw));
        wood*=1.-.171*edge*smoothstep(.51,.76,raw)-.323*cut;
        wood+=vec3(.032,.023,.012)*ring;
        wood=mix(wood,vec3(.734,.668,.526),clamp(powder+grit*.477,.0,.813));
        rough=clamp(.821*rough+.193+powder*.257,.371,.935);
        height=.006*scatter+.143*cut+.037*powder;
        vec3 grain_normal=mat3(VIEW_MATRIX)*vec3(-ridges.y,.0,ridges.x);
        NORMAL=normalize(NORMAL+grain_normal*(.531-.333*powder));
    }
    vec3 dx=normalize(dFdx(VERTEX)+vec3(.00001,.0,.0));
    vec3 dy=normalize(dFdy(VERTEX)+vec3(.0,.00001,.0));
    NORMAL=normalize(NORMAL-dFdx(height)*dx-dFdy(height)*dy);
    ALBEDO=wood;
    ROUGHNESS=rough;
    SPECULAR=.299;
}

