shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D turf:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D turf_n:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D path:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D path_n:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D pebble:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D current_map:filter_linear_mipmap,repeat_enable;
uniform float wet=0.;
uniform float season=0.;
varying vec2 lawn;
void vertex(){
    lawn=VERTEX.xz;
}
float track(vec2 p, vec2 a, vec2 b) {
    vec2 v=b-a;
    return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.));
}
void fragment(){
    vec2 p=lawn;
    vec2 q=(p+vec2(24.,-8.))/vec2(82.,54.);
    float a=atan(q.y,q.x);
    float r=length(q)+.058*sin(3.*a)+.043*cos(5.*a)-.036*sin(2.*a);
    if(r<1.11)discard;
    float broad=texture(current_map,p*.014).b;
    float micro=texture(current_map,p*.481).r;
    float y=p.y+2.16*sin(.087*p.x)+1.14*sin(.151*p.x);
    float avenue=abs(y+61.);
    float rim=abs(r-1.184)*58.;
    float spur=track(p,vec2(-24.,75.),vec2(-24.,110.));
    spur=min(spur,track(p,vec2(-24.,110.),vec2(86.,125.)));
    spur=min(spur,track(p,vec2(32.,-45.),vec2(87.,-51.)));
    spur=min(spur,track(p,vec2(42.,-51.),vec2(43.,-103.)));
    float routes=min(min(rim,avenue*.78),spur);
    float soil=1.-smoothstep(1.17,1.93,routes+1.24*(micro-.5)+1.641*(broad-.5));
    vec2 extent=min(vec2(160.,135.)-abs(p),vec2(88.-p.x,180.));
    if(min(extent.x,extent.y)<(.27+micro*3.71+broad*1.47))discard;
    vec3 grass=texture(turf,p*.297).rgb;
    vec3 plant=texture(turf,mat2(vec2(.741,.68),vec2(-.68,.741))*p*.113).rgb;
    grass=mix(grass,plant,broad*.59)*mix(vec3(.539,.787,.461),vec3(1.108,1.118,.765),broad);
    grass*=mix(vec3(1.),vec3(1.38,.864,.518),season);
    vec3 dirt=texture(path,p*.329).rgb;
    vec3 rocks=texture(pebble,p*.416).rgb;
    dirt=mix(dirt,rocks,micro*.537)*vec3(.92,.864,.782);
    ALBEDO=mix(grass,dirt,soil)*(.839+.348*micro)*(1.-wet*.231);
    NORMAL_MAP=mix(texture(turf_n,p*.297).rgb,texture(path_n,p*.329).rgb,soil);
    NORMAL_MAP_DEPTH=.593*(1.-smoothstep(21.,104.,length(VERTEX)));
    ROUGHNESS=.893-.332*wet;
    SPECULAR=.202;
}