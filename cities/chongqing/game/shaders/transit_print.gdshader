shader_type spatial;
render_mode cull_back;
uniform sampler2D ink : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float night = 0.0;
void fragment(){
    vec4 paper=texture(ink,UV);
    if(paper.a<0.44){discard;}
    int id=int(UV2.x+0.5);
    if(id<4){
        paper.rgb*=vec3(0.012,0.152,0.082);
    }
    if(id==48){
        vec2 uv=UV*vec2(125.0,112.0);
        vec2 d=abs(fract(uv+0.5)-0.5);
        vec2 aa=fwidth(uv)+0.0001;
        float weather=sin(UV.x*621.0+UV.y*31.0)+sin(UV.x*283.0-UV.y*21.0);
        float seam=min(smoothstep(0.0,aa.x,d.x),smoothstep(0.0,aa.y,d.y));
        paper.rgb*=mix(1.0,0.964+weather*0.037+0.052*seam,1.0-smoothstep(0.10,0.64,aa.x));
    }
    ALBEDO=paper.rgb;
    ROUGHNESS=0.55;
    EMISSION=paper.rgb*(0.12+(UV2.y<0.0?-UV2.y:night*UV2.y));
}
