shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform float rain=0.;
uniform float autumn=0.;
uniform float open_flower=1.;
varying vec3 dye;
varying float kind;
varying float angle_seed;
varying float height;
varying float age;
varying float close_view;

float hash2(vec2 p) {
    vec3 a=fract(p.xyx*vec3(.1031,.11369,.13787));
    a+=dot(a,a.yzx+19.19);
    return fract((a.x+a.z)*a.y);
}
float cloud(vec2 p) {
    vec2 i=floor(p);
    vec2 f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(hash2(i),hash2(i+vec2(1.,0.)),f.x),
               mix(hash2(i+vec2(0.,1.)),hash2(i+1.),f.x),f.y);
}
void vertex() {
    vec3 root=MODEL_MATRIX[3].xyz;
    kind=COLOR.a;
    // Vertex colour is stored in sRGB to retain the dark greens in 8 bits.
    dye=pow(COLOR.rgb,vec3(2.17));
    age=UV2.x;
    angle_seed=fract(dot(root.xz,vec2(.17311,.05273)));
    vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    close_view=1.-smoothstep(3.2,12.9,distance(CAMERA_POSITION_WORLD,p));
    if(kind<.67) {
        // UV2 for petals is the offset from their receptacle, in metres.
        if(kind>.19 && kind<.34) {
            vec2 reach=UV2;
            float fold=1.-open_flower;
            VERTEX.xz-=reach*fold*.574;
            VERTEX.y+=length(reach)*fold*.715;
        }
        vec2 flow=p.xz+vec2(978.,1980.);
        float t=TIME*(1.+rain*.24);
        float a=dot(flow,vec2(1.73,2.08))+t*1.87;
        float b=dot(flow,vec2(-3.71,1.04))+t*2.67;
        float bob=(sin(a)+.417*sin(b))*(1.+rain*.32);
        float wave=kind>.36 && kind<.47?.00067:.00187;
        VERTEX.y+=wave*bob;
        VERTEX.xz+=vec2(cos(a),sin(b))*.004;
    } else {
        // Rooted plants follow the same wind field as the surrounding reeds.
        float sway=clamp(VERTEX.y,.0,1.12);
        float wind=sin(dot(p.xz,vec2(.318,.536))+TIME*(1.85+rain*.641));
        wind+=.43*sin(dot(p.xz,vec2(1.26,-.613))+p.y*.368+TIME*2.46)
              +.16*sin(angle_seed*15.+p.y*2.61+TIME*3.29);
        vec2 d=wind*sway*sway*vec2(.079,.037);
        VERTEX.x+=dot(d,MODEL_MATRIX[0].xz)/max(.09,dot(MODEL_MATRIX[0].xz,MODEL_MATRIX[0].xz));
        VERTEX.z+=dot(d,MODEL_MATRIX[2].xz)/max(.09,dot(MODEL_MATRIX[2].xz,MODEL_MATRIX[2].xz));
    }
    height=VERTEX.y;
}
void fragment() {
    vec3 col=dye;
    vec3 up=mat3(VIEW_MATRIX)*vec3(0.,1.,0.);
    if(dot(NORMAL,VIEW)<0.)NORMAL=-NORMAL;
    float rough=.762;
    float shine=.188;
    float glow=.173;
    float dry=autumn;
    float sharp=close_view;
    if(kind<.19) {
        vec2 q=UV;
        float r=length(q);
        float mid=1.-smoothstep(.0,.064,r);
        float sunburn=age*.097;
        float wax=.0;
        if(sharp>.006) {
            // Unequal length branches meet a basal fan of radial veins.
            float angle=atan(q.y,q.x+.00001);
            vec2 bias=UV2+angle_seed*3.;
            float mottling=cloud(6.4*q+bias)*.684+cloud(19.*q-bias)*.316;
            float a=angle*7.5+.087*sin(angle*5.)+.341*sin(r*3.+age*5.);
            float b=abs(sin(a));
            float rib=(1.-smoothstep(.019,.16,b*r))*smoothstep(.028,.29,r);
            float fork=abs(sin(a*2.+1.49*r));
            float fine=(1.-smoothstep(.01,.108,fork))*smoothstep(.35,.81,r);
            float flecks=cloud(q*38.+bias);
            float spots=smoothstep(.692,.883,mottling*.52+flecks*.51);
            sunburn+=sharp*(.319*smoothstep(.92,.995,r)*(.38+age)+spots*(.38+age*.6));
            col*=1.+sharp*((mottling-.51)*.48+.262*rib+.093*fine+.052*(flecks-.5));
            float bevel=.047*cos(2.*a)+.024*cos(4.*a+3.*r);
            vec3 ripple=mat3(VIEW_MATRIX)*vec3(-q.y,.0,q.x);
            NORMAL=normalize(NORMAL+sharp*bevel*ripple);
            // Beads form sparse, rounded lenses on waxy leaves after rain.
            vec2 tile=q*11.;
            vec2 id=floor(tile);
            float seed=hash2(id+bias);
            vec2 off=fract(tile)-vec2(.28+.43*hash2(id*.34),.25+.49*hash2(id+.78));
            float radius=.044+seed*.139;
            float drop=(1.-smoothstep(radius*.69,radius,length(off)))*step(.918-.244*rain,seed);
            wax=drop*sharp*(1.-smoothstep(.87,.986,r));
            NORMAL=normalize(NORMAL+wax*mat3(VIEW_MATRIX)*vec3(off.x,.0,off.y)*5.);
        }
        col=mix(col,vec3(.222,.132,.029),min(.91,sunburn));
        col*=.836+.189*smoothstep(.08,.76,r);
        col+=vec3(.204,.19,.057)*mid;
        rough=.506+.101*age-.323*wax;
        shine=.31+.374*wax;
        glow=.079;
        dry*=.63+age*.31;
    } else if(kind<.34) {
        // A creamy throat grades into the coloured rim. Fine fibres follow
        // each curved petal, and are suppressed beyond close-up distance.
        float x=abs(UV.x),y=UV.y;
        float fibre=sin(22.*UV.x-1.4*y)+.42*sin(49.*UV.x+y*2.);
        col*=.857+.203*x+.061*fibre*sharp;
        col=mix(vec3(.82,.442,.061),col,smoothstep(.0,.186,y));
        rough=.542;
        shine=.258;
        glow=.341;
        dry*=.996;
    } else if(kind<.67) {
        col*=.973+.091*UV.y;
        rough=.615;
    } else {
        if(kind<.84) {
            float x=abs(UV.x),y=UV.y;
            float rib=1.-smoothstep(.025,.168,x);
            float lines=sin(36.*x+.83*y)+.42*sin(15.*x-y);
            col*=.921+.197*x+sharp*(.212*rib+.056*lines);
            NORMAL=normalize(mix(NORMAL,up,.268));
        } else if(kind<.94) {
            col*=.874+.139*abs(UV.x)+.131*UV.y;
            glow=.328;
            rough=.539;
        }
        col*=.567+.52*smoothstep(-.049,.331,height);
    }
    float y=dot(col,vec3(.232,.694,.074));
    vec3 amber=vec3(1.47,.903,.336)*min(y,.209);
    col=mix(col,amber,clamp(dry*.871,0.,1.));
    ALBEDO=col*(1.-rain*.157);
    BACKLIGHT=ALBEDO*(glow-rain*.047);
    ROUGHNESS=clamp(rough-rain*.144,.106,.94);
    SPECULAR=shine+rain*.082;
}

