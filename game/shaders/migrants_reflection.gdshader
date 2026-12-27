shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, world_vertex_coords;

// Project a second, lightweight copy of the animated skeleton through the
// horizontal water plane. The reflected position is view dependent.
uniform float water = .099;
uniform int lake = 1;
uniform float passage = 1.;
varying vec2 surface;
varying float fade;
void vertex() {
    vec3 eye=CAMERA_POSITION_WORLD;
    float h=max(.005,VERTEX.y-water);
    vec3 image = vec3(VERTEX.x,water-h,VERTEX.z);
    float t=clamp((eye.y-water)/max(.001,eye.y-image.y),0.,1.);
    vec3 p=mix(eye,image,t);
    float shimmer = sin(21.*p.x+9.7*p.z+4.2*TIME) + .62*cos(33.*p.z-17.*p.x+3.8*TIME);
    surface=p.xz+vec2(.024,.017)*shimmer;
    fade=(1.-smoothstep(1.6,4.5,h))*smoothstep(.09,.38,eye.y-water);
    VERTEX=vec3(surface.x,water+.006,surface.y);
}
void fragment(){
    vec2 p=surface;
    // Discard projections across the observation decks and shoreline.
    if(lake==1 && p.y> -2073.6) discard;
    if(lake==2 && (p.y> -10181.3 || p.x< -6177.)) discard;
    if(lake==3 && length((p+vec2(1465.,1440.))/vec2(241.,147.))>.98) discard;
    if(lake==4){
        vec2 q=p+vec2(5910.,2085.);
        if(length(q/vec2(129.,66.))>.992 || max(abs(q.x),abs(q.y))<5.8) discard;
    }
    float a=sin(p.y*41.+p.x*16.+4.8*TIME)+.62*sin(p.y*27.-p.x*9.-4.1*TIME);
    ALBEDO=pow(COLOR.rgb,vec3(2.17))*vec3(.59,.63,.69)+vec3(.018,.022,.019);
    ALPHA=fade*passage*(.065+.086*smoothstep(-.65,.47,a));
}
