shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform sampler2D terrain:filter_linear,repeat_disable;
uniform sampler2D current_map:filter_linear_mipmap,repeat_enable;
uniform vec3 sky_reflect:source_color=vec3(.44,.56,.68);
uniform vec3 sun_glint:source_color=vec3(.98,.89,.72);
uniform vec3 sun_dir=vec3(.43,.65,.396);
uniform float breeze=.75;
uniform float shower=0.;
uniform mat4 mirror_matrix;
uniform float mirror_plane=114.64;
uniform float mirror_gain=0.;
uniform sampler2D mirror_map:source_color,filter_linear,repeat_disable;
varying vec2 pool;
void vertex(){
    pool=VERTEX.xz;
}
float profile(vec3 direction,vec2 p,float d,float width){
    vec2 uv=(p+direction.xz*d+vec2(7682.,11326.))/vec2(8196.,8708.);
    float hill=dot(textureLod(terrain,uv,0.).rg,vec2(1.9921875,510.));
    return smoothstep(-width,width,hill+5.2-mirror_plane-direction.y*d);
}
void fragment(){
    vec2 world=pool+vec2(-3968.,-9904.);
    float time=TIME;
    vec3 left=texture(current_map,pool*.16+time*vec2(.038,.013)).rgb;
    vec3 roll=texture(current_map,pool*.317-time*vec2(.048,.033)+.071*left.rg).rgb;
    vec3 ripple=texture(current_map,pool*.811+time*vec2(.083,.017)+.043*roll.rg).rgb;
    float clear=1.-smoothstep(12.,64.,length(VERTEX));
    vec2 slope=(.071*(left.rg-.5)+.058*(roll.rg-.5)+clear*.048*(ripple.rg-.5))*(.44+.64*breeze+.72*shower);
    slope*=.636+.733*left.b;
    if(shower>.001 && clear>.05){
        vec2 c=fract(pool*1.61)-.5;
        float t=fract(time*1.87+dot(vec2(.323,.614),floor(pool*1.61)));
        slope+=shower*clear*c*.266*sin(length(c)*68.-t*26.)*exp(-abs(length(c)-t*.39)*22.)*(1.-t);
    }
    vec3 up=normalize(vec3(slope.x,1.,slope.y));
    NORMAL=mat3(VIEW_MATRIX)*up;
    vec3 eye=normalize(mat3(INV_VIEW_MATRIX)*VIEW);
    vec3 ray=reflect(-eye,up);
    float fresnel=pow(1.-clamp(dot(eye,up),0.,1.),4.);
    vec2 q=(pool+vec2(24.,-8.))/vec2(82.,54.);
    float a=atan(q.y,q.x);
    float r=length(q)+.058*sin(3.*a)+.043*cos(5.*a)-.036*sin(2.*a);
    float shallow=smoothstep(.783,1.03,r+.04*(roll.b-.5));
    float far_hill=max(profile(ray,world,326.,5.),profile(ray,world,630.,8.));
    float wood=profile(ray,world,175.,3.9);
    vec3 reflected=mix(sky_reflect*.812,vec3(.087,.149,.163),far_hill);
    reflected=mix(reflected,vec3(.056,.109,.059),wood);
    float shore=.9+.087*left.b;
    reflected=mix(reflected,vec3(.082,.124,.048),smoothstep(shore,1.03,r)*.78);
    float light=pow(max(dot(normalize(sun_dir),ray),0.),385.);
    vec3 bed=mix(vec3(.013,.088,.094),vec3(.075,.149,.079),shallow)*(.81+.33*roll.b);
    ALBEDO=mix(bed,reflected,.278+.584*fresnel);
    EMISSION=sky_reflect*(.062+.07*fresnel)*(1.-max(wood,far_hill))+sun_glint*light*.67;
    float pier=max(abs(pool.x+21.)-8.8,abs(pool.y-64.)-5.6);
    ALBEDO*=mix(.29,1.,smoothstep(-.5,1.36,pier));
    ROUGHNESS=.114+.108*shower;
    SPECULAR=.415;
    if(mirror_gain>.001){
        vec4 c=mirror_matrix*vec4(world.x,mirror_plane,world.y,1.);
        vec2 uv=.5+c.xy*vec2(.5,-.5)/max(c.w,.001);
        uv+=vec2((mat3(VIEW_MATRIX)*vec3(slope.x,0.,slope.y)).x,-dot(eye.xz,slope))*(.477-.281*fresnel);
        vec2 bounds=smoothstep(vec2(0.),vec2(.04),min(uv,1.-uv));
        vec4 reflection=texture(mirror_map,uv);
        float weight=reflection.a*bounds.x*bounds.y*mirror_gain;
        float gain=(.324+.515*fresnel)*weight;
        ALBEDO*=1.-gain;
        EMISSION=EMISSION*(1.-weight)+reflection.rgb*vec3(.769,.829,.868)*gain;
        SPECULAR*=1.-.85*weight;
    }
}