shader_type spatial;
render_mode cull_disabled;
// An original ink-on-silk scroll. The image is drawn in paper coordinates
// so the ink stays fixed when the visitor or the sun moves.
float hash(vec2 q){
    vec3 p=fract(q.xyx*vec3(.147,.189,.133));
    p+=dot(p,p.yzx+19.19);
    return fract((p.x+p.y)*p.z);
}
float noise2(vec2 p){
    vec2 c=floor(p);
    vec2 a=smoothstep(vec2(0.),vec2(1.),fract(p));
    return mix(mix(hash(c),hash(c+vec2(1.,0.)),a.x),mix(hash(c+vec2(0.,1.)),hash(c+vec2(1.)),a.x),a.y);
}
float wash(vec2 p){
    return .51*noise2(p)+.26*noise2(p*2.21)+.15*noise2(p*4.67)+.08*noise2(p*9.11);
}
void fragment(){
    vec2 uv=UV;
    float y=uv.y;
    float x=uv.x;
    float fibres=noise2(uv*vec2(138.,290.));
    vec3 paper=vec3(.82,.708,.491)*(.917+.112*fibres);
    float stain=wash(uv*4.5);
    float sun=1.-smoothstep(.048,.053,length((uv-vec2(.69,.215))*vec2(1.,1.611)));
    paper=mix(paper,vec3(.52,.083,.042),sun*.83);
    float ink=.089*stain;
    for(int i=0;i<4;i++){
        float k=float(i);
        vec2 coord=vec2(4.*x+k*41.,8.*k+.211*uv.y);
        float ridge=.213+.122*k+.263*wash(coord)+.058*sin(x*8.+k*11.);
        float depth=y-ridge+.008*(fibres-.5);
        float cloud=smoothstep(.0,.006,depth)*(1.-smoothstep(.01,.216,depth));
        float mark=wash(vec2(x*41.+y*11.,y*13.));
        ink=max(ink,cloud*(.16+.169*k)*(.52+mark));
    }
    float edge=.909-.074*cos(x*6.4)+.042*wash(uv*11.);
    float near_shore=smoothstep(edge-.003,edge+.01,y);
    ink+=near_shore*(.41+.43*wash(uv*21.));
    float ripple=smoothstep(.82,.92,noise2(uv*vec2(15.,336.)))*smoothstep(.69,.87,y);
    ink+=ripple*.42;
    for(int i=0;i<7;i++){
        float f=float(i);
        float xo=.019+f*.067;
        float t=.868+.036*f-y;
        float dx=abs(x-xo-.022*sin(t*10.+f));
        float trunk=(1.-smoothstep(.002,.007,dx))*smoothstep(.0,.01,t)*(1.-smoothstep(.183,.238,t));
        float twigs=(1.-smoothstep(.014,.091,dx))*(1.-smoothstep(.172,.231,t))*smoothstep(.05,.087,t);
        ink=max(ink,.74*trunk+twigs*(.27+.736*wash(uv*47.)));
    }
    ALBEDO=mix(paper,vec3(.019,.029,.026),clamp(ink,0.,.97));
    ROUGHNESS=.87;
}
