shader_type spatial;
render_mode blend_mix,cull_disabled,depth_draw_never;
uniform float night = 0.0;
void fragment(){
    vec3 n=FRONT_FACING?NORMAL:-NORMAL;
    vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
    float fresnel=pow(1.0-abs(dot(n,VIEW)),3.5);
    float reflection=smoothstep(-0.06,0.36,ray.y);
    vec3 c=COLOR.rgb*COLOR.rgb;
    ALBEDO=c*(reflection*0.63+0.28);
    NORMAL=n;
    ROUGHNESS=0.155;
    METALLIC=0.23;
    EMISSION=c*0.15*(1.0-0.86*night)*reflection;
    ALPHA=clamp(UV2.y+fresnel*0.53,0.0,0.86);
}
