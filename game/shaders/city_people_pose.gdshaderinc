// All scans and their separately culled accessories use this deformation.
// A rigid purchase follows the fitted grip instead of shearing with the arm.
uniform int outfit=0;
instance uniform vec3 coat;
instance uniform vec3 pants;
instance uniform vec4 left_pose;
instance uniform vec4 right_pose;
instance uniform vec4 body;
instance uniform float offset;
instance uniform vec4 persona;
instance uniform vec4 attention;
instance uniform vec3 apron;
instance uniform vec3 trek;
instance uniform vec4 hiking_pose;
uniform float wet=0.;

mat2 rotate2(float angle0){
    float c=cos(angle0),s=sin(angle0);
    return mat2(vec2(c,s),vec2(-s,c));
}
float eyes_y(){
    return outfit==1?1.756:(outfit==2?1.755:(outfit==3?1.765:(outfit==4?1.753:1.758)));
}
vec3 costume(vec3 point,vec3 weights,int fitting,out vec2 spins){
    bool staff_pole=fitting==5;
    bool carried=fitting==3||staff_pole;
    bool camera_phone=abs(persona.w-4.)<.25;
    vec3 p=point;
    if(carried){
        p=outfit==1?vec3(-.237,.859,.051):vec3(-.238,.85,.056);
        weights=vec3(1.,0.,0.);
    }
    float y=p.y;
    float side=p.x<.0?-1.:1.;
    float tempo=TIME*(1.26+.184*persona.z)+offset;
    float breath=sin(tempo*1.14)+.37*cos(tempo*.617);
    float moving=body.w;
    float neck=smoothstep(1.527,1.641,y);
    if(fitting==1)neck=1.;
    if(fitting==2)neck=.0;
    float chest=weights.z;
    float figure=persona.z-.5;
    float lean=(.005*breath+.017*moving)*chest;
    float twist=.013*sin(tempo*.744)*chest;
    float pitch=.0;
    if(fitting==0){
        float cheek=smoothstep(1.58,1.668,y)*(1.-smoothstep(1.738,1.784,y));
        p.x*=1.+figure*.189*cheek;
        p.z+=figure*.015*cheek*smoothstep(.055,.137,p.z);
        float lip=smoothstep(.068,.104,p.z)*(1.-smoothstep(.009,.024,abs(y-1.695)));
        p.y+=lip*attention.w*.0031*smoothstep(.005,.026,abs(p.x));
        p.y-=lip*attention.w*.0024*(1.-smoothstep(1.685,1.697,y));
        p.z+=.0036*breath*smoothstep(1.057,1.229,p.y)*(1.-smoothstep(1.396,1.545,p.y))*smoothstep(.022,.127,p.z);
    }
    vec4 leg=side<.0?left_pose:right_pose;
    if(moving>.0&&weights.g>.0){
        float ankle=leg.z*(1.-smoothstep(.060,.169,y));
        float knee=leg.y*(1.-smoothstep(.433,.562,y));
        vec2 foot=vec2(.09,.0)+rotate2(ankle)*(p.yz-vec2(.09,.0));
        vec2 shin=vec2(.515,.0)+rotate2(knee)*(foot-vec2(.515,.0));
        p.yz=mix(p.yz,vec2(.94,.0)+rotate2(leg.x)*(shin-vec2(.94,.0)),weights.g);
        pitch+=(ankle+knee+leg.x)*weights.g;
        p.x-=side*(outfit==1?.015:.044)*(1.-smoothstep(.09,.91,y));
    }
    float holding=side<.0?persona.w:0.;
    float framing=.0;
    if(camera_phone)framing=smoothstep(-.296,.49,sin(tempo*.513));
    if(weights.r>.0&&(moving>.0||holding>.0||length(apron)>.001)){
        float swing=leg.w*moving*(.853+.264*persona.z);
        float bend=-.083-max(.0,-swing)*.415;
        if(holding>.0){
            swing*=holding<1.5?.54:.101;
            bend=holding<1.5?-.059:-1.126+.046*breath;
            if(camera_phone){
                swing-=mix(.406,1.196,framing)+.023*breath;
                bend=-1.116-.034*breath;
            }else if(abs(holding-5.)<.25){
                swing=hiking_pose.x;
                bend=hiking_pose.y;
            }else if(holding>5.5){
                swing=leg.w*.44*moving;
                bend=-.572-.066*breath;
            }
        }else if(moving<.01){
            bend=-.33-side*.107+.036*breath;
        }
        float elbow=bend*(1.-smoothstep(1.115,1.283,y));
        vec2 wrist=vec2(1.19,-.031)+rotate2(elbow)*(p.yz-vec2(1.19,-.031));
        p.yz=mix(p.yz,vec2(1.493,-.018)+rotate2(swing)*(wrist-vec2(1.493,-.018)),weights.r);
        if(holding>.0)p.x+=(camera_phone?.118:-.034)*weights.r*(1.-smoothstep(.84,1.29,y));
        pitch+=(swing+elbow)*weights.r;
    }
    if(moving>.0){
        p.x+=body.y*smoothstep(.12,.90,y);
        p.y+=body.x;
        twist+=body.z*(chest+weights.r*(1.-chest))*(1.-neck*.84);
    }else{
        p.x+=.0082*sin(tempo*.491)*smoothstep(.14,1.08,y);
        p.y+=.0027*breath*chest;
    }
    p.yz=vec2(.94,.0)+rotate2(lean)*(p.yz-vec2(.94,.0));
    p.xz=rotate2(twist)*p.xz;
    float gaze=neck*(attention.x+.062*sin(tempo*.578)+.041*cos(tempo*.407));
    float nod=neck*(attention.y+.019*breath+.013*cos(tempo*.412));
    if(camera_phone){
        gaze+=neck*.153;
        nod+=neck*mix(.485,-.107,framing);
    }
    p.yz=vec2(1.585,.012)+rotate2(nod)*(p.yz-vec2(1.585,.012));
    p.xz=vec2(.0,.012)+rotate2(gaze)*(p.xz-vec2(.0,.012));
    if(fitting==0&&y<.871){
        p.y+=dot(p.xz,trek.xy)*(1.-smoothstep(.097,.873,y));
    }
    if(staff_pole){
        // The hand carries the cork handle. The opposite foot's planted
        // phase fixes the pole tip in world space, then the basket lifts.
        vec3 tip=vec3(-.361,hiking_pose.zw);
        vec3 shaft=p-tip;
        vec3 side_pin=normalize(cross(shaft,vec3(.0,.0,1.)));
        vec3 back_pin=normalize(cross(side_pin,shaft));
        p+=point.y*shaft+point.x*side_pin+point.z*back_pin;
        pitch=atan(shaft.z,shaft.y);
    }else if(carried){
        pitch=holding<1.5?-.32*moving*leg.w+.013*breath:.022*breath;
        if(camera_phone)pitch+=mix(.373,-.229,framing);
        point.yz=rotate2(pitch)*point.yz;
        point.xz=rotate2(twist)*point.xz;
        p+=point;
    }
    spins=vec2(pitch+lean+nod,twist+gaze);
    return p;
}
vec3 rotate_frame(vec3 frame,vec2 angles0){
    frame.yz=rotate2(angles0.x)*frame.yz;
    frame.xz=rotate2(angles0.y)*frame.xz;
    return frame;
}
