shader_type spatial;
#include "res://shaders/habitat_contact.gdshaderinc"
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform float day=1.;
uniform vec3 eye;
varying vec3 wing;
void vertex(){
    vec2 root=MODEL_MATRIX[3].xz;
    float seed=INSTANCE_CUSTOM.x;
    float move=TIME*(.68+.384*seed)+seed*211.;
    float visit=smoothstep(-.72,-.073,sin(move*.826));
    float d=distance(root,eye.xz);
    vec3 foot=MODEL_MATRIX[3].xyz-vec3(0.,INSTANCE_CUSTOM.w,0.);
    vec3 contact=stem_contact(foot,1.165);
    float startled=smoothstep(.016,.529,contact.z);
    float hover=max(visit,startled);
    vec3 p=VERTEX;
    float lift=sin(TIME*(62.+seed*24.)+2.67*startled)*.916+.29;
    float flap=mix(.108+.05*sin(move*5.),lift,.08+.92*hover);
    float s=p.x;
    p.x=cos(flap)*s;
    p.y+=abs(s)*sin(flap);
    p*=day*(1.-smoothstep(11.,18.,d))*(.886+.212*seed);
    float a=move+sin(move*1.81)*.48;
    float turn=a+1.57;
    p.xz=mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)))*p.xz;
    p.y+=.024+hover*(.341+.184*sin(a*2.12)+.062*sin(move*6.8))+.54*startled;
    p.xz+=hover*vec2(.661*cos(a),.39*sin(a*2.));
    vec2 dart=contact.xy+vec2(-contact.y,contact.x)*(seed>.5?.64:-.64);
    p.xz+=vec2(dot(dart,MODEL_MATRIX[0].xz),dot(dart,MODEL_MATRIX[2].xz))*.683;
    VERTEX=p;
    wing=COLOR.rgb*mix(vec3(.98,.95,.865),vec3(1.1,.638,.216),smoothstep(.56,.59,seed));
    NORMAL=vec3(0.,1.,0.);
}
void fragment(){
    if(!FRONT_FACING)NORMAL=-NORMAL;
    ALBEDO=wing;
    BACKLIGHT=wing*.39;
    ROUGHNESS=.93;
}
