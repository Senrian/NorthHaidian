shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
varying float seed;
void vertex(){
    // Only rotate around the vertical axis, preserving the cup's centre.
    vec3 cam = normalize(CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz);
    vec3 side = normalize(cross(vec3(0.,1.,0.),cam)+vec3(.00001,0.,0.));
    seed = MODEL_MATRIX[3].x;
    vec3 p = MODEL_MATRIX[3].xyz + side*VERTEX.x + vec3(0.,VERTEX.y,0.);
    POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p,1.);
}
void fragment(){
    float h = 1.-UV.y;
    float f = TIME*1.39 - 9.*h + seed;
    float x = UV.x-.5-.15*h*h;
    float cloud = 0.;
    for(int i=0;i<3;i++){
        float k = float(i);
        float spread = .033 + h*.156;
        float path = x+.035*(k-1.) + (.028+.104*h)*sin(f*(.83+.1*k)+1.9*k);
        cloud += exp(-pow(abs(path/spread),2.))*(.6+.4*sin(1.57*f+k*4.13));
    }
    ALBEDO = vec3(.92,.93,.91);
    ALPHA = .115*cloud*smoothstep(.0,.13,h)*(1.-smoothstep(.11,.99,h));
}
