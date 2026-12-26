shader_type spatial;
render_mode cull_disabled,specular_schlick_ggx;
uniform float baked : hint_range(0.,1.) = .0;
uniform bool cut=false;
uniform int part=0;
varying vec3 p;
varying float edge;

float hash(vec2 n) {
    vec3 v=fract(vec3(n.xyx)*vec3(.10311,.11369,.13787));
    v+=dot(v,v.yzx+19.19);
    return fract((v.x+v.y)*v.z);
}
float noise(vec2 n) {
    vec2 c=floor(n),u=fract(n);
    u=u*u*(3.-2.*u);
    return mix(mix(hash(c),hash(c+vec2(1.,0.)),u.x),mix(hash(c+vec2(0.,1.)),hash(c+1.),u.x),u.y);
}
void vertex(){
    p=VERTEX;
    if(part==2)p.yz=-p.yz;
    edge=1.-abs(NORMAL.y);
    vec2 xy=p.xz/.172;
    float r=length(xy),a=atan(xy.y,xy.x);
    float scale=sin(a*4.)+.896*cos(a*7.)+.58*sin(a*13.)+.224*sin(a*35.);
    VERTEX.xz*=1.+r*.016*scale;
    float air=smoothstep(.451,.89,noise(xy*5.79)+.117*(noise(xy*14.)-.5));
    float curl=.00152*(noise(xy*3.4)-.5)+.00094*(noise(xy*15.1)-.5);
    curl+=air*(.00131+.00395*baked)*(1.-smoothstep(.631,.997,r));
    VERTEX.y+=sign(VERTEX.y)*curl;
}
void fragment(){
    bool crumb=UV.x<-.5;
    vec2 xy=p.xz/.172;
    bool portion=xy.y<.0 && abs(xy.x)<-xy.y*.415;
    if(crumb && part!=2 && !cut)discard;
    if(!crumb&&((part==2&&!portion)||(cut&&part!=2&&portion)))discard;
    if(dot(VIEW,NORMAL)<.0)NORMAL=-NORMAL;
    float r=length(xy);
    float a=atan(xy.y,xy.x);
    float grain=noise(xy*223.)-.5;
    float rough=noise(xy*72.);
    float air=noise(xy*5.79);
    float middle=noise(xy*19.);
    float grain2=noise(xy*35.);
    float fold=47.*r-a+6.*noise(xy*2.63)+.92*noise(xy*13.);
    float rings=sin(fold);
    float pocket=air+.37*middle+.24*grain2+.18*rough;
    float spot=smoothstep(.735,1.298,pocket+.16*rings+.25*grain);
    spot+=.36*smoothstep(.32,.96,r)+.16*(grain2-.5);
    float crack=(1.-smoothstep(.023,.182,abs(sin(fold+grain2*.681))))*smoothstep(.116,.385,r)*middle;
    vec3 raw=mix(vec3(.586,.426,.241),vec3(.779,.676,.473),.19+.616*pocket);
    vec3 gold=mix(vec3(.826,.499,.178),vec3(.419,.135,.018),smoothstep(.141,.717,spot));
    gold=mix(gold,vec3(.104,.021,.0047),smoothstep(.741,1.168,spot));
    vec3 col=mix(raw,gold,baked)+.061*grain+.024*rings;
    col*=1.-.336*crack*baked;
    // Hollow scallions cut across the grain. Alignments vary with the fold.
    vec2 cell=xy*11.6;
    vec2 c=floor(cell);
    vec2 q=fract(cell)-.5;
    float seed=hash(c);
    float alpha=seed*31.4;
    q=mat2(vec2(cos(alpha),-sin(alpha)),vec2(sin(alpha),cos(alpha)))*q;
    q.x+=.763*q.y*q.y;
    float chip=max(abs(q.x)*mix(2.81,5.62,seed),abs(q.y)*6.7);
    float hollow=abs(length(q*vec2(1.,1.384))-.241)*13.;
    float chive=(1.-smoothstep(.674,1.,mix(chip,hollow,step(.866,seed))))*step(.676,seed);
    col=mix(col,mix(vec3(.057,.219,.014),vec3(.034,.073,.008),baked)*(.8+.47*seed),chive*.91);
    float pores=noise(xy*163.)+.38*noise(xy*49.);
    float pit=smoothstep(.971,1.218,pores);
    col*=.941+.096*pores-.276*pit;
    // Rolled layers along the rim and on the cut face.
    if(edge>.062 || crumb){
        float layer=(p.y*1321.+.84*grain2+2.61*air+.251*rough);
        float peel=smoothstep(.41,.97,sin(layer));
        vec3 inside=mix(vec3(.724,.482,.216),vec3(.432,.21,.041),peel);
        col=mix(col,inside,(crumb?.96:smoothstep(.063,.869,edge)*.72)*baked);
        col*=1.-.151*peel*(.491+middle);
    }
    float bump=.00046*grain2+.00021*rough+.000078*grain+.000213*chive-.000186*crack-.00013*pit;
    vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
    vec3 n=dx*dFdx(bump)/max(.00000021,dot(dx,dx))+dy*dFdy(bump)/max(.00000021,dot(dy,dy));
    NORMAL=normalize(NORMAL-.67*n);
    ALBEDO=clamp(col,vec3(.006),vec3(1.));
    ROUGHNESS=clamp(.766-baked*(.233+.203*middle)+.139*grain-.068*chive+.094*pit,.264,.89);
    SPECULAR=.26+.183*baked;
}

