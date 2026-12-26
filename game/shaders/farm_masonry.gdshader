shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D rough : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform float strength=1.;
uniform vec3 scale=vec3(1.);
uniform float contrast=.6;
uniform float wet=0.;
uniform int kind=0;
varying vec3 p;
varying vec3 orientation;

void vertex(){
    p=VERTEX;
    orientation=NORMAL;
}
void fragment(){
    vec3 n=abs(orientation);
    vec3 q=p*scale;
    vec2 uv=n.y>.68 ? q.xz : vec2(n.x>n.z ? q.z : q.x,-q.y);
    vec3 rgb=texture(albedo,uv).rgb;
    vec3 bump=texture(normal_tex,uv).xyz*2.-1.;
    float finish=texture(rough,uv).r;
    float luminance=dot(rgb,vec3(.245,.611,.144));
    vec3 pigment=mix(vec3(luminance),rgb,.086);
    vec3 colour=tint*(pigment*contrast+vec3(1.-contrast)*.109);
    float foot=1.-smoothstep(.347,.688,p.y);
    float front=step(2.31,p.z);
    float tile=abs(p.x);
    float post=min(abs(tile-2.34),min(abs(tile-4.48),abs(tile-6.62)));
    float run=1.-smoothstep(.037,.268,post);
    float shadow=1.;
    float coat=.0;
    float abrasion=.0;
    // Stone is sheltered beneath the roof. Water climbs through exposed
    // joints at the bottom, with pale bloom just above the dark damp patch.
    vec2 plane=vec2(n.x>n.z ? p.z : p.x,p.y);
    float irregular=sin(plane.x*3.677+sin(plane.y*6.31))*.42+.33*sin(plane.x*9.91-plane.y*3.621);
    float salt=texture(rough,plane*vec2(.684,.352)+vec2(.154,.372)).r;
    if(kind==0){
        float crowned=1.-smoothstep(.01,.218,abs(p.y-1.015));
        float under_sill=crowned*front*(1.-step(2.692,p.z));
        float course=(1.-smoothstep(.261,.373,p.y))*step(3.405,p.z);
        // A broader, irregular tide line stays visible when the wall dries.
        float leak=texture(normal_tex,plane*vec2(.334,.147)+vec2(.257,.63)).g-.5;
        float splash=.528+.091*irregular+.128*(salt-.783)+.071*run+.073*leak;
        float stain=1.-smoothstep(splash-.073,splash+.019,p.y+.033*bump.y);
        if(p.z>3.462||p.z< -3.36||tile>6.724){
            stain=max(stain*.69,1.-smoothstep(.071,.369,p.y-.074*irregular));
        }
        float rim=1.-smoothstep(.009,.058,abs(p.y-splash-.041-.019*bump.x));
        float mortar=smoothstep(.111,.361,luminance);
        vec3 aged_lime=vec3(.149,.147,.136)*(.963+.21*leak+.097*irregular);
        colour=mix(colour,aged_lime,mortar*.743);
        colour*=.972+.139*irregular+.209*(finish-.732)-.142*under_sill+.16*leak;
        colour=mix(colour,vec3(.134,.135,.119),.323*rim*(.54+.44*salt));
        float lichen=stain*smoothstep(.682,.996,salt+.218*irregular+.145*bump.x+.093*leak);
        colour=mix(colour,vec3(.046,.059,.032),.59*lichen);
        float reveal=front*step(2.39,p.z)*(1.-step(2.616,p.z));
        shadow-=.279*under_sill+.176*run*reveal+.119*course;
        shadow*=1.-.157*stain;
        coat=stain*.673+.126*run+.104*foot;
    }else{
        float stair=smoothstep(3.513,3.826,p.z)*(1.-smoothstep(1.07,1.364,tile));
        float track=(1.-smoothstep(.132,.972,tile))*front;
        float joint=1.-smoothstep(.002,.014,abs(mod(p.x,.729)-.3645));
        float marble=sin(p.z*21.443+.28*irregular+sin(p.x*11.871));
        abrasion=n.y*track*clamp(.57+.14*marble+.237*salt,.0,1.);
        float edge=1.-smoothstep(.008,.084,abs(p.z-2.608));
        shadow-=.193*edge*front+.319*foot*(1.-n.y);
        shadow-=.173*(1.-step(3.57,p.z))*front*joint*n.y*foot;
        colour*=.92+.144*abrasion+.092*salt+.042*irregular;
        coat=clamp(.169*foot+.742*stair+.196*smoothstep(3.21,3.673,p.z)+.073*joint,.0,1.);
    }
    float damp=clamp(coat*(.45+.69*wet),.0,1.);
    vec3 dp1=dFdx(VERTEX),dp2=dFdy(VERTEX);
    vec2 duv1=dFdx(uv),duv2=dFdy(uv);
    vec3 edge1=cross(dp2,NORMAL),edge2=cross(NORMAL,dp1);
    vec3 T=edge1*duv1.x+edge2*duv2.x;
    vec3 B=edge1*duv1.y+edge2*duv2.y;
    float f=inversesqrt(max(1e-16,max(dot(T,T),dot(B,B))));
    NORMAL=normalize(NORMAL+strength*(1.-.239*abrasion)*(T*bump.x-B*bump.y)*f);
    ALBEDO=colour*(.23+.77*shadow)*(1.-damp*.311);
    AO=clamp(shadow,.32,1.);
    AO_LIGHT_AFFECT=.194;
    SPECULAR=.234+.164*damp;
    ROUGHNESS=clamp(finish*.81+.173-damp*.199-.141*abrasion,.359,.959);
}
