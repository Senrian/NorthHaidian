shader_type spatial;
render_mode cull_disabled;
uniform sampler2D flora : filter_linear_mipmap_anisotropic,repeat_disable;
uniform float night = 0.0;
varying vec3 tint;
void vertex(){
    vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    float wave=sin(1.26*TIME+p.x*0.26+p.z*0.31)+0.36*sin(3.51*TIME+p.y*0.8);
    VERTEX.xz+=vec2(0.066,0.023)*wave*UV.x*UV.x;
    tint=pow(COLOR.rgb,vec3(2.18));
}
void fragment(){
    vec4 leaf=texture(flora,(UV2+mix(vec2(0.006),vec2(0.994),UV))*0.5);
    float fade=smoothstep(18.0,190.0,length(VERTEX));
    if(leaf.a<mix(0.33,0.12,fade)){discard;}
    vec3 n=NORMAL;
    vec3 up=mat3(VIEW_MATRIX)*vec3(0.0,1.0,0.0);
    vec3 lateral=normalize(cross(up,n)+vec3(0.01,0.0,0.0));
    vec3 leafDir=lateral*(leaf.r-0.5)+up*(leaf.g-0.5);
    NORMAL=normalize(n+leafDir*(1.35-fade)+up*0.43);
    ALBEDO=tint*clamp(leaf.b*1.68,0.33,1.53)*(0.65+0.39*UV.x);
    ROUGHNESS=0.74;
    SPECULAR=0.16;
    BACKLIGHT=tint*0.27;
    EMISSION=tint*night*0.19;
}
