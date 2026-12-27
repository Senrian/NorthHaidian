shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform float rain = 0.;
varying vec2 run;
void vertex() {
    run=VERTEX.xz;
}
void fragment(){
    float t=TIME;
    vec2 p=run;
    float curl=sin(15.*p.x+21.*p.y-t*7.)*.41+sin(5.*p.y-t*1.7+8.*p.x)*.67;
    float r=cos(p.y*38.-t*8.4+curl*.74)*.12;
    float b=sin(14.*p.x+9.*p.y-2.*t)*.13;
    vec3 normal=normalize(vec3(b,.96,r)*(1.+rain*vec3(.7,0.,.74)));
    NORMAL=mat3(VIEW_MATRIX)*normal;
    float edge=smoothstep(.13,.29,abs(p.x+5.48));
    float sky=pow(1.-max(0.,dot(NORMAL,VIEW)),3.);
    vec3 bed=mix(vec3(.067,.115,.079),vec3(.038,.054,.021),edge);
    ALBEDO=mix(bed,vec3(.227,.321,.363),sky)*(.84+.17*curl);
    ROUGHNESS=.119+.101*rain;
    SPECULAR=.41;
}
