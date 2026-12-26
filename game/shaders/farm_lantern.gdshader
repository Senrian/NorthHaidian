shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform sampler2D weave : repeat_enable, filter_linear_mipmap;
uniform float flame=.49;
varying vec3 pos;
void vertex(){pos=VERTEX;}
void fragment(){
    float centre=abs(pos.x)<3.4 ? 1.819 : 5.732;
    vec3 local_pos=pos-vec3(centre*sign(pos.x),2.604,3.638);
    float polar=atan(local_pos.x,local_pos.z);
    float latitude=local_pos.y/.302;
    float collar=1.-smoothstep(.69,.986,abs(latitude));
    vec2 uv=vec2(polar*.318309886,latitude*.442);
    float linen=texture(weave,uv).r;
    float strand=texture(weave,uv*vec2(1.691,4.812)).r;
    float rib=smoothstep(.752,.998,cos(12.*polar));
    float fullness=clamp(1.-abs(latitude-.04),.0,1.);
    float margin=smoothstep(.75,.97,abs(latitude));
    float beam=.968+.082*linen+.112*(strand-.577)-.114*rib;
    float hot=exp(-2.91*(latitude-.09)*(latitude-.09));
    float seed=.985+.059*sin(centre*2.466*sign(pos.x)+1.);
    ALBEDO=mix(vec3(.512,.029,.012),vec3(.237,.008,.007),margin)*beam;
    EMISSION=mix(vec3(.592,.035,.009),vec3(.987,.194,.027),hot)
        *flame*seed*beam*(.294+.54*collar+.226*fullness);
    BACKLIGHT=vec3(.081,.015,.004);
    ROUGHNESS=.77;
    SPECULAR=.176;
}
