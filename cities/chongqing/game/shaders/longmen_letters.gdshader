shader_type spatial;
render_mode cull_back;
uniform sampler2D ink:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float night=0.0;
void fragment(){
    vec4 ts=texture(ink,UV);
    if(ts.a<0.39){discard;}
    float lamp=UV2.y;
    ALBEDO=ts.rgb;
    METALLIC=UV2.x<2.0?0.334:0.04;
    ROUGHNESS=0.431;
    EMISSION=ts.rgb*(0.117+(lamp<0.0?-lamp:lamp*night));
}
