shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Thin skin of cooking water in the enamel kettle. Two populations of
// bubbles rise, rupture and leave expanding ripples with staggered phases.
uniform float simmer=0.;
varying vec2 pan;
float grain(vec2 p) {
    vec3 a=fract(p.xyx*vec3(.1031,.1378,.1187));
    a+=dot(a,a.yxz+17.72);
    return fract((a.y+a.z)*a.x);
}
vec4 fizz(vec2 q,float t) {
    vec2 i=floor(q);
    float seed=grain(i+.318);
    float age=fract(seed+t*(.644+grain(i+1.42)));
    vec2 v=fract(q)-.278-vec2(grain(i+1.),grain(i+2.))*.41;
    float d=length(v);
    float burst=smoothstep(.41,.72,age);
    float radius=.023+age*(.097+.084*seed)+.21*burst;
    float bubble=(1.-smoothstep(radius-.025,radius+.02,d))*(1.-burst)*smoothstep(.0,.19,age);
    float ring=(1.-smoothstep(.003,.043,abs(radius-d)))*smoothstep(.24,.57,age)*(1.-smoothstep(.72,.97,age));
    vec2 normal=v*(bubble*6.9+ring*1.83);
    return vec4(normal,ring,bubble);
}
void vertex() {
    pan=VERTEX.xz;
}
void fragment() {
    float r=length(pan);
    float edge=smoothstep(.116,.176,r);
    float a=sin(86.*pan.x+24.*pan.y+TIME*3.7);
    float b=sin(73.*pan.y-39.*pan.x-TIME*3.2);
    vec4 pop=fizz(pan*32.+.05*vec2(b,a),TIME*1.47);
    pop+=fizz(pan*62.-1.71-.052*vec2(a,b),TIME*2.13)*(.36+.784*edge);
    float bright=clamp(pop.z*.56+pop.w*.29,.0,1.);
    vec2 wave=vec2(a,b)*(.009+simmer*.087)+pop.xy*simmer;
    wave-=pan*smoothstep(.157,.17,r)*1.31;
    NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(wave.x,.0,wave.y));
    // Reflection of the real timber window behind the pot. Intersect the
    // reflected view with its plane, including the 337 mm lattice spacing.
    vec3 reflected=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
    float travel=(.549+pan.y)/max(.03,-reflected.z);
    vec2 q=vec2(pan.x+.018,1.189)+reflected.xy*travel;
    float frame=(1.-smoothstep(.983,1.047,abs(q.x)))*smoothstep(1.102,1.214,q.y)*(1.-smoothstep(2.589,2.651,q.y));
    frame*=smoothstep(.0,.079,-reflected.z);
    float slat=abs(fract(q.x/.337+.5)-.5);
    frame*=smoothstep(.043,.112,slat)*smoothstep(.021,.063,min(abs(q.y-1.46),abs(q.y-2.26)));
    float fresnel=.074+.45*pow(1.-max(.0,dot(NORMAL,VIEW)),3.);
    vec3 color=mix(vec3(.071,.079,.059),vec3(.043,.084,.041),simmer);
    float shade=1.-smoothstep(.057,.136,length(pan*vec2(1.241,.863))+.014*a);
    color*=1.-.632*shade*simmer;
    color+=vec3(.781,.743,.616)*frame*fresnel;
    color+=vec3(.028,.019,.011)*smoothstep(.124,.145,r);
    ALBEDO=mix(color*(1.-edge*.579),vec3(.391,.374,.283),bright*simmer);
    ROUGHNESS=.102+simmer*.093;
    SPECULAR=.647;
    METALLIC=.134;
}
