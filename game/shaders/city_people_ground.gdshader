shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
varying vec2 footprint;
varying vec2 gait;
void vertex(){
    footprint=VERTEX.xz;
    gait=INSTANCE_CUSTOM.xy;
}
float sole(vec2 p,float step0,float side){
    float swing=smoothstep(.56,1.,step0);
    float lift=sin(swing*3.141593);
    float z=.058+1.29*(.28-step0+swing)*gait.y;
    vec2 q=vec2(p.x-side*.097,p.y-z)*vec2(10.39,5.733);
    return exp(-dot(q,q))*(1.-.87*lift*gait.y);
}
void fragment(){
    vec2 base=footprint*vec2(2.91,2.68);
    float feet=sole(footprint,gait.x,-1.)+sole(footprint,fract(gait.x+.5),1.);
    ALBEDO=vec3(.021,.018,.018);
    ALPHA=(.183*exp(-dot(base,base))+.251*feet)*(1.-smoothstep(17.,31.,length(VERTEX)));
}
