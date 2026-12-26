shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fibres : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int axis=0;
uniform float wet=0.;
varying vec3 pos;
varying vec3 facing;
void vertex(){
    pos=VERTEX;
    facing=NORMAL;
}
void fragment(){
    vec3 n=normalize(facing);
    vec2 q=axis==0?pos.xz:(axis==1?pos.zx:pos.yx);
    float board=axis==0?floor((-pos.z-5.)/.203):floor((q.y+19.)*3.7);
    float tone=fract(sin(board*657.31)*824.631);
    q.y+=axis==2?pos.z:(pos.y*.931);
    q=q*vec2(.361,1.286)+vec2(.77,.42)*tone;
    vec3 a=texture(grain,q).rgb;
    vec3 b=texture(grain,q*2.481+.371).rgb;
    vec2 noise=texture(fibres,q).rg-.5;
    vec3 bump=axis==0?vec3(noise.x,.0,noise.y):(axis==1?vec3(noise.y,.0,noise.x):vec3(noise.y,noise.x,.0));
    NORMAL=normalize(mat3(VIEW_MATRIX)*normalize(n+(bump-n*dot(bump,n))*.853));
    float line=1.-smoothstep(-.582,-.416,pos.y+b.g*.185);
    float damp=max(line,wet*.759);
    float wear=smoothstep(.312,.848,n.y);
    vec3 timber=mix(a,b,.262)*vec3(1.136,1.027,.943)*(.896+.284*tone);
    timber=mix(timber,vec3(.267,.223,.186),wear*(.162+.216*b.g));
    ALBEDO=timber*(1.-.537*damp);
    ROUGHNESS=.761-.348*damp+.121*b.g;
    SPECULAR=.297+.156*damp;
    AO=.881+.119*wear;
}
