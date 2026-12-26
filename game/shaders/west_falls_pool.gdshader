shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D current_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slate : source_color, filter_linear_mipmap, repeat_enable;
uniform float rain=0.;
uniform vec4 rings[4];
varying vec3 site;
varying vec3 world_pos;

void vertex(){
    site=VERTEX;
    float ripple=sin(site.x*2.23+site.z*2.17-TIME*1.74)*.0048+
        sin(site.x*5.73-site.z*2.87+TIME*3.26)*.0038;
    VERTEX.y+=ripple*min(1.,UV.x*9.);
    world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
    float depth=UV.x;
    if(depth<.003)discard;
    vec2 p=site.xz;
    vec2 left=p-vec2(-1.198,-24.68);
    vec2 right=p-vec2(1.274,-24.561);
    float d1=length(left);
    float d2=length(right);
    float distance0=min(d1,d2+.141);
    vec2 bearing=(d1<d2?left:right)/max(.059,min(d1,d2));
    float time0=TIME;
    vec2 breeze=vec2(.037,-.051)*time0;
    vec4 undulation=texture(current_map,vec2(p.x*.195,p.y*.268)+breeze);
    vec4 wind=texture(current_map,p*.533-breeze*1.712+(undulation.rg-.5)*.13);
    vec4 wavelet=texture(current_map,p*1.18+vec2(.051,-.165)*time0+wind.rg*.048);
    float plume=1.-smoothstep(.29,3.15+.852*rain,distance0+.975*(undulation.b-.5));
    vec2 jet_turn=vec2(1.196*p.x,(distance0-.961*time0)*1.08);
    vec4 jets=texture(current_map,jet_turn+wavelet.rg*.159);
    float rings0=sin(d1*7.13-time0*8.11+wind.r*.74)/(1.+d1*d1*.167)+
        cos(d2*8.16-time0*9.36+wind.g*.93)/(1.+d2*d2*.131);
    vec2 slope=((undulation.rg-.5)*.092+(wind.rg-.5)*.088+(wavelet.rg-.5)*.047)*(1.+.864*rain);
    slope+=bearing*rings0*.067+(jets.rg-.5)*plume*.497;
    float bubble=.0;
    for(int i=0;i<4;i++){
        vec4 event0=rings[i];
        if(event0.w>.0){
            vec2 shift=p-event0.xy;
            float r=length(shift);
            float crest=r-event0.z*1.38;
            float strength=event0.w*(1.-smoothstep(.068,1.484,event0.z));
            float rim=(1.-smoothstep(.026,.337,abs(crest)))*strength;
            slope+=shift/max(.01,r)*rim*sin(crest*54.)*.337;
            bubble+=rim*(1.-smoothstep(.0,.47,event0.z));
        }
    }
    vec3 up=normalize(vec3(slope.x,1.,slope.y));
    NORMAL=normalize(mat3(VIEW_MATRIX)*up);
    float incidence=1.-max(.0,dot(NORMAL,VIEW));
    float fresnel=incidence*incidence*incidence;
    float streak=jets.a*.378+wind.a*.291+wavelet.b*.391+wind.b*.368+undulation.a*.164;
    float froth=smoothstep(.271,.765,plume*streak+.39*(1.-smoothstep(.142,.693,distance0))+bubble);
    float lip=1.-smoothstep(.015,.141,depth);
    froth+=lip*.217*smoothstep(.429,.869,streak);
    vec3 deep=mix(vec3(.094,.194,.169),vec3(.019,.089,.102),smoothstep(.0,.671,depth));
    deep+=vec3(.056,.103,.139)*(.724*fresnel+.219*wind.b);
    vec3 foam=mix(vec3(.434,.567,.572),vec3(.911,.95,.916),wavelet.b);
    ALBEDO=deep;
    ROUGHNESS=.078+.054*wind.r+.132*rain;
    SPECULAR=.523;
    float alpha=.228+.218*depth+.538*fresnel;
    // A reflection ray intersects the rock shelves and the same ballistic
    // arcs as the upper and lower cascades. No second scene or frame copy.
    vec3 ray=reflect(normalize(world_pos-CAMERA_POSITION_WORLD),up);
    float forwardness=smoothstep(.122,.487,-ray.z);
    float gleam=(.184+.621*fresnel)*(1.-plume);
    vec3 reflected=vec3(.118,.218,.235);
    if(forwardness>.0&&gleam>.022){
        float dz=max(.105,-ray.z);
        vec3 wall=site+ray*max(.0,(site.z+27.18)/dz);
        float recede=3.72*smoothstep(1.92,2.61,wall.y);
        wall+=ray*(recede/dz);
        vec2 rock_uv=vec2(wall.x*.219,wall.y*.314+wall.x*.038);
        float grit=texture(current_map,rock_uv*.414).b;
        vec3 granite=texture(slate,rock_uv+grit*.093).rgb*vec3(.357,.466,.433);
        float crest=10.896+3.683*sin(wall.x*.351)+5.87*grit;
        float sky=smoothstep(crest-1.56,crest+.495,wall.y);
        vec3 canopy=mix(granite,vec3(.046,.117,.055),smoothstep(.214,.879,grit)*.712);
        vec3 shade=mix(canopy,reflected,sky);
        bool upper=wall.y>2.37;
        float stage=upper?8.561:2.453;
        float age=sqrt(max(.0,2.*(stage-wall.y)/9.81));
        float face_z=(upper?-30.28:-26.171)+(upper?2.044:2.16)*age;
        vec3 point=site+ray*max(.0,(site.z-face_z)/dz);
        float center=upper?-1.38+.72*age:-.78-.579*age;
        float right_center=1.03+.334*age;
        float dx=upper?abs(point.x-center):min(abs(point.x-center),abs(point.x-right_center)*1.33);
        float streaks=texture(current_map,vec2(point.x*.657,age-time0)).b;
        float white=(1.-smoothstep(.538,1.38,dx+.451*streaks))*(1.-smoothstep(stage-.045,stage+.22,point.y));
        white*=smoothstep(-.182,.043,point.y)*(.297+.586*streaks);
        reflected=mix(reflected,mix(shade,vec3(.427,.581,.593),white),forwardness);
    }
    ALBEDO=mix(ALBEDO,reflected,gleam);
    alpha=mix(alpha,.966,gleam);
    SPECULAR*=1.-gleam*.876;
    ALBEDO=mix(ALBEDO,foam,froth);
    SPECULAR=mix(SPECULAR,.217,froth);
    ROUGHNESS=mix(ROUGHNESS,.428,froth);
    ALPHA=mix(alpha,.955,froth)*smoothstep(.002,.087,depth);
}
