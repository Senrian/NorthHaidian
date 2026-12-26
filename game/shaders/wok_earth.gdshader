shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform sampler2D earth : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D humus : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D humus_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wet=0.;
uniform float rain=0.;
uniform float growth=1.;
varying vec3 plot;
varying vec3 n;
void vertex() {
    plot=VERTEX;
    n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
    // Water advances from the spout side through the ridges. Pockets in
    // between stay glossy a little longer than the tops of the ridges.
    vec2 p=plot.xz+vec2(.6,.41)*plot.y;
    vec2 q=mat2(vec2(.8,.6),vec2(-.6,.8))*p*.713+vec2(.26,.43);
    vec2 r=p*.613-vec2(.117,.214);
    vec3 roots=texture(humus,q).rgb;
    vec3 dirt=texture(earth,r).rgb;
    float pebbles=smoothstep(.016,.183,roots.r*.717+dirt.r*.417);
    float shade=1.-.456*(1.-smoothstep(.018,.151*max(.37,growth),UV.x))*smoothstep(.0,.492,growth);
    float hollow=clamp((.214-plot.y)*13.,.0,1.);
    float wash=smoothstep(.0,.24,1.31*wet+p.x*.366-.519+roots.g*.316);
    float damp=max(rain,wash);
    vec3 soil=mix(dirt*vec3(.488,.391,.336),roots*vec3(.598,.461,.407),pebbles*.398);
    soil*=.812+.188*COLOR.r;
    vec2 norm=mix(texture(earth_n,r).xy,texture(humus_n,q).xy,pebbles)*2.-1.;
    vec3 d=mat3(VIEW_MATRIX)*vec3(norm.x,0.,norm.y);
    NORMAL=normalize(mat3(VIEW_MATRIX)*n+d*(.639-.183*damp));
    ALBEDO=soil*shade*(1.-damp*.437-hollow*.214);
    AO=.827-.23*hollow;
    ROUGHNESS=clamp(.957-damp*(.309+.214*hollow),.283,.974);
    SPECULAR=.171+.217*damp;
}
