shader_type spatial;
render_mode cull_disabled,unshaded,blend_add,depth_draw_never;
uniform float night=0.0;
void fragment(){
    vec2 v=(UV-0.5)*2.0;
    float d=dot(v,v);
    float bloom=max(0.0,1.0-d);
    ALBEDO=COLOR.rgb*COLOR.rgb;
    ALPHA=bloom*bloom*night*UV2.y;
    if(UV2.x>0.5){
        // Narrow, slowly drifting strands of vapour, visible in daylight too.
        float h=UV.y;
        float t=TIME*1.93+UV2.x;
        float a=(0.032+0.17*h)*sin(t-8.36*h)+0.087*sin(1.56*t-16.71*h);
        float b=0.12+0.175*sin(t*0.82-7.45*h+2.12);
        float w=0.086+0.22*h;
        float band=(v.x-a)/w;
        float thread=(v.x-b)/(w*0.59);
        float roll=0.6+0.37*sin(2.03*t-14.2*h);
        float density=exp(-band*band)*roll+0.496*exp(-thread*thread)*(1.0-roll);
        float fade=smoothstep(0.0,0.076,h)*(1.0-smoothstep(0.12,1.0,h));
        ALPHA=UV2.y*fade*density*(1.0-smoothstep(5.0,14.0,length(VERTEX)));
    }
}
