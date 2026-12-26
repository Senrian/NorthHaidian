shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, diffuse_lambert;

uniform sampler2D current_map : filter_linear_mipmap, repeat_enable;
varying vec3 cloud_data;
varying float puff_age;
void vertex(){
    // Recycle ballistic drops entirely on the GPU. UV gives billboard
    // offsets, UV2 packs period and phase, normal gives initial velocity.
    float age=fract(TIME/UV2.x+UV2.y);
    float mist=COLOR.r;
    float t=age*UV2.x;
    vec3 offset=NORMAL*t*COLOR.b*7.2;
    offset.y-=4.905*t*t*(1.-mist);
    if(mist>.5){
        offset.x+=sin(1.78*TIME+UV2.y*37.)*.249*t;
        offset.z+=.07*t;
    }
    vec3 u=INV_VIEW_MATRIX[0].xyz;
    vec3 v=INV_VIEW_MATRIX[1].xyz;
    float spread=COLOR.g*(mist>.5?(.7+age*1.36):.066);
    VERTEX+=offset+spread*(UV.x*u+UV.y*v*(mist>.5?.726:1.72));
    NORMAL=normalize(vec3(.0,.717,.697));
    cloud_data=vec3(mist,COLOR.a,UV2.y);
    puff_age=age;
}
void fragment(){
    float edge=1.-smoothstep(.023,1.,dot(UV,UV));
    float life=smoothstep(.0,.134,puff_age)*(1.-smoothstep(.616,1.,puff_age));
    float opacity=cloud_data.y*edge*life;
    if(cloud_data.x>.5){
        vec2 drift=UV*.273+cloud_data.z*vec2(.872,1.652)+vec2(.018,-.068)*TIME;
        vec4 vapor=texture(current_map,drift);
        float curl=texture(current_map,drift*1.73+vapor.rg*.128).b;
        opacity*=smoothstep(.21,.79,vapor.b*.67+curl*.483);
    }
    if(opacity<.005)discard;
    ALBEDO=vec3(.759,.873,.889);
    SPECULAR=.214;
    ROUGHNESS=.611;
    ALPHA=opacity;
}
