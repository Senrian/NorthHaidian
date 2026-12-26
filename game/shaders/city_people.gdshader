shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/city_people_pose.gdshaderinc"
uniform sampler2D fabric : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D detail : hint_normal,filter_linear_mipmap;
instance uniform vec3 dye_hair;
instance uniform vec3 sneaker;
varying vec3 rest;
void vertex(){
    rest=VERTEX;
    vec2 angles;
    VERTEX=costume(VERTEX,COLOR.rgb,0,angles);
    NORMAL=rotate_frame(NORMAL,angles);
    TANGENT=rotate_frame(TANGENT,angles);
    BINORMAL=rotate_frame(BINORMAL,angles);
}
float edge(float d,float width){
    float aa=min(.009,.62*fwidth(d));
    return 1.-smoothstep(max(.0,width-aa),width+aa+.0001,abs(d));
}
float thread(vec2 q){
    vec3 v=fract(q.xyx*vec3(.1031,.11369,.13787));
    v+=dot(v,v.yzx+19.19);
    return fract((v.x+v.y)*v.z);
}
vec3 cloth_pattern(vec3 base,vec3 p,float brightness){
    float design=persona.x;
    float x=abs(p.x);
    float front=smoothstep(.046,.119,p.z);
    float side=smoothstep(.137,.208,x);
    vec2 q=p.xy+vec2(.19*p.z,.052*p.z-.311*x*x);
    vec3 c=base;
    vec3 accent=mix(vec3(.631,.647,.614),vec3(.021,.033,.045),smoothstep(.16,.42,dot(coat,vec3(.28,.61,.11))));
    if(design<.5){
        // Classic oxford placket and pearly sewn buttons.
        float seam=edge(p.x,.013)*front;
        c*=1.-.19*seam;
        float hole=length(vec2(p.x,mod(p.y-1.43+.048,.096)-.048));
        c=mix(c,vec3(.529,.522,.499),.81*edge(hole,.0043)*front);
    }else if(design<1.5){
        float band=edge(fract(q.y*12.8)-.5,.156);
        c=mix(c,accent,.637*band);
    }else if(design<2.5){
        vec2 weave=fract(q*vec2(16.7,17.1))-.5;
        float checks=.24*edge(weave.x,.165)+.21*edge(weave.y,.187);
        c=mix(c,accent,checks);
        c*=1.-.373*max(edge(weave.x-.256,.038),edge(weave.y-.271,.047));
    }else if(design<3.5){
        // Two contrasting woven bands run down the outside sleeve.
        float sleeve=smoothstep(.21,.26,x);
        c*=1.-.362*side;
        float stripe=edge(abs(p.z+.023)-.012,.006);
        c=mix(c,accent,.721*stripe*sleeve);
        c*=1.-.406*edge(p.x,.005)*front;
    }else if(design<4.5){
        float yoke=smoothstep(1.353,1.367,q.y);
        c=mix(c,accent,.544*yoke);
        c*=1.-.262*edge(q.y-1.338,.0029);
    }else if(design<5.5){
        float pocket=max(abs(q.x-.094)-.045,abs(q.y-1.324)-.058);
        float patch=(1.-smoothstep(-.003,.0,pocket))*front;
        c*=1.+.253*patch-.452*edge(pocket,.0026)*front;
        c=mix(c,accent,.348*edge(q.y-1.364,.007)*patch);
    }else if(design<6.5){
        float throat=.021+.089*smoothstep(1.175,1.561,p.y);
        float opening=1.-smoothstep(throat-.003,throat+.003,x);
        c=mix(c,accent,.81*opening*front);
        c*=1.-.314*edge(x-throat-.007,.003)*front;
    }
    return c*brightness;
}
vec3 counter(vec3 p,vec3 c,float luma,float grain){
    float x=abs(p.x);
    float face=smoothstep(.022,.078,p.z)*(1.-smoothstep(.179,.201,p.z));
    float width=.106+.076*(1.-smoothstep(1.139,1.377,p.y));
    float strap=.078+.041*smoothstep(1.38,1.569,p.y);
    float brace=edge(x-strap,.016)*smoothstep(1.374,1.408,p.y);
    float bib=(1.-smoothstep(width-.003,width,x))*smoothstep(.863,.87,p.y)*(1.-smoothstep(1.406,1.413,p.y));
    // Staff with fitted apron meshes have a separate swinging cloth bib.
    // The band still follows the knitted sweater behind hair and glasses.
    float cut=max(bib,brace)*(1.-smoothstep(1.554,1.59,p.y))*mix(face,1.,smoothstep(1.421,1.535,p.y));
    if(outfit==0||outfit==3){
        cut=brace*(1.-smoothstep(1.572,1.596,p.y));
        if(outfit==3)cut*=smoothstep(.041,.132,luma);
    }
    float seam=max(edge(x-width+.008,.0016),edge(p.y-1.399,.0019))*bib;
    vec2 pocket=vec2(p.x-.009,p.y-1.137+.007*cos(p.x*19.));
    float patch=max(abs(pocket.x)-.122,abs(pocket.y)-.068);
    vec3 canvas=apron*(.58+.712*luma+.195*grain);
    canvas*=1.-.21*edge(patch-.004,.004)+.133*(1.-smoothstep(-.003,.0,patch));
    vec3 stitch=vec3(.548,.467,.307);
    canvas=mix(canvas,stitch,.561*max(seam,edge(patch+.006,.0014)));
    float eyelet=length(vec2(x-.08,p.y-1.392));
    canvas=mix(canvas,vec3(.472,.322,.113),edge(eyelet-.004,.002));
    float leaf=length(vec2((x-.036)*.6,p.y-1.329+.627*(x-.036)));
    canvas=mix(canvas,stitch,.762*(1.-smoothstep(.006,.009,leaf)));
    return mix(c,canvas,cut);
}
void fragment(){
    vec3 p=rest;
    float x=abs(p.x);
    float y=p.y;
    float zoom=1.-smoothstep(6.,16.,length(VERTEX));
    vec3 c=texture(fabric,UV,-.48*zoom).rgb;
    float l=dot(c,vec3(.213,.716,.071));
    float neutral=1.-smoothstep(.151,.347,(c.r-c.g)/max(.031,c.r));
    float upper=smoothstep(.871,.941,y)*(1.-smoothstep(1.557,1.613,y))*neutral;
    float lower=smoothstep(.108,.179,y)*neutral;
    vec2 fabric_coord=p.xy+p.z*vec2(.43,.19);
    float fleck=thread(floor(fabric_coord*732.))-.5;
    float pore=thread(floor(fabric_coord*294.))-.5;
    float density=1.-smoothstep(.00138,.0052,length(fwidth(fabric_coord)));
    float twill=sin(fabric_coord.x*1295.+fabric_coord.y*515.)*cos(fabric_coord.y*1130.)*density;
    // Keep the actual complexion in scan space. The scans use different
    // white balances; avoid dyeing cuffs or hair with the skin correction.
    float warm=(c.r-c.b)/max(.048,c.r);
    float head=smoothstep(1.463,1.573,y);
    float hand=(1.-smoothstep(1.004,1.09,y))*smoothstep(.171,.231,x)*smoothstep(.648,.774,y);
    if(outfit==3)hand=smoothstep(.18,.221,p.z)*(1.-smoothstep(.979,1.08,y));
    float complexion=max(head,hand)*smoothstep(.079,.241,warm)*smoothstep(.033,.111,l);
    if(outfit==3)complexion=max(complexion,max(head,hand)*smoothstep(.119,.295,l)*smoothstep(.031,.154,warm));
    if(outfit==2){
        float arm=smoothstep(.142,.207,x)*smoothstep(.859,.991,y)*(1.-smoothstep(1.274,1.4,y));
        complexion=max(complexion,arm*smoothstep(.127,.259,warm)*smoothstep(.134,.343,l));
    }
    upper*=1.-complexion;
    lower*=1.-complexion;
    float cloth=.0;
    float smoothness=.786;
    if(y<1.613){
        float waist=outfit==1?1.122:(outfit==3?1.078:.949);
        float shade;
        if(outfit==0){
            upper*=1.-smoothstep(.031,.098,l);
            shade=.153+52.*l;
        }else{
            float mask=outfit==2?smoothstep(.041,.164,l):smoothstep(.107,.327,l);
            if(outfit==4)mask*=smoothstep(-.044,.019,c.r-c.b);
            upper*=mask;
            shade=l*(outfit==2?4.12:1.193);
        }
        lower*=(1.-smoothstep(waist-.062,waist+.037,y))*(1.-upper);
        shade=clamp(shade,.023,1.52);
        vec3 dyed=coat*shade;
        if(upper>.007&&zoom>.0)dyed=mix(dyed,cloth_pattern(coat,p,shade),zoom);
        c=mix(c,dyed,upper);
        float denominator=outfit==0?7.1:(outfit==1?36.7:4.27);
        float fade=smoothstep(.033,.186,l);
        float knee=(1.-smoothstep(.01,.123,abs(y-.521)))*smoothstep(.016,.122,p.z);
        vec3 jeans=pants*clamp(l*denominator,.059,1.31)*(1.+.119*knee+.047*fade);
        c=mix(c,jeans,lower*.864);
        cloth=max(upper,lower);
        c*=1.+(.143*fleck+.081*pore+.075*twill)*cloth*zoom;
        if(length(apron)>.001&&y>.851){
            c=counter(p,c,l,fleck*zoom);
        }
        c*=1.-wet*.198*cloth;
    }
    if(y<.146&&(outfit==0||outfit==2||outfit==4)){
        // Off-white rubber sole and foxing stay distinct from the upper.
        float trim=smoothstep(.021,.033,y)*(1.-smoothstep(.115,.141,y));
        float cut=smoothstep(.168,.513,l);
        float lateral=abs(x-.092);
        float lace=edge(mod(p.z+.016,.028)-.014,.0023)*smoothstep(.049,.072,p.z);
        lace*=edge(lateral,.028)*smoothstep(.06,.096,y);
        vec3 leather=sneaker*l*1.19;
        leather=mix(leather,vec3(.58,.568,.534),.69*lace);
        leather*=1.-.264*edge(y-.046-.198*p.z,.0029);
        c=mix(c,mix(c*.717,leather,trim),cut);
        smoothness=.694;
    }
    if(y>1.571){
        // Preserve the scan highlights and hairline. The short-haired
        // original is ginger and has a very different luminance range.
        float fringe=1.-smoothstep(.041,.084,l);
        float scalp=max(smoothstep(1.801,1.84,y),1.-smoothstep(.012,.068,p.z));
        float level=outfit==0?.008:(outfit==1?.032:.019);
        if(outfit==2){
            fringe=(1.-smoothstep(.155,.237,l))*smoothstep(.091,.243,warm);
            scalp=max(scalp,smoothstep(1.659,1.727,y)*(1.-smoothstep(.063,.096,p.z)));
            scalp=max(scalp,smoothstep(.584,.712,warm));
            level=.117;
        }
        float pigment=fringe*scalp*smoothstep(1.604,1.701,y);
        if(outfit==1||outfit==3||outfit==4)pigment*=.626;
        float sheen=clamp(l/level,.16,2.38);
        float strand=thread(floor(vec2(p.x*851.+y*145.,p.z*815.+y*53.)));
        c=mix(c,dye_hair*sheen*(1.+.327*(strand-.5)*zoom),.945*pigment);
        complexion*=1.-pigment;
    }
    if(y>1.598&&zoom>.0){
        float age=persona.y;
        float face=smoothstep(.056,.104,p.z)*smoothstep(.08,.275,l);
        float hair=1.-smoothstep(.01,.069,l);
        float strand=thread(floor(vec2(p.x*875.+y*183.,p.z*727.)));
        float silver=hair*age*age*smoothstep(1.681,1.83,y)*(.174+.826*smoothstep(.051,.093,x));
        c+=vec3(.229,.233,.236)*silver*(.284+.716*strand)*zoom;
        float eyeline=eyes_y();
        float dx=x-(outfit==0||outfit==2?.033:.036);
        float dy=y-eyeline;
        float crease=edge(dy+.015-.004*dx*dx/.0005,.00172)*edge(dx,.024);
        float wrinkle=edge(x-.027-(1.708-y)*.333,.002)*edge(y-1.691,.022);
        float shadow=.113*crease+.156*wrinkle;
        if(outfit==0||outfit==2)shadow+=.232*(1.-smoothstep(1.65,1.709,y))*(.417+.583*strand);
        c*=1.+face*zoom*((persona.z-.5)*.168+fleck*.047-age*shadow);
        if(p.z>.073&&x<.071){
            float ellipse=sqrt(dx*dx/.000408+dy*dy/.000093);
            float lid=(1.-smoothstep(.76,1.114,ellipse))*smoothstep(.014,.576,attention.z);
            float rolling=smoothstep(-.0018,.0018,dy+.015*attention.z-.0095);
            vec3 skin=outfit==3?vec3(.61,.427,.345):vec3(.474,.269,.194);
            skin*=.844+.135*smoothstep(-.008,.007,dy)+.054*fleck;
            skin*=1.-.51*edge(dy+.003-.003*dx*dx/.000412,.00187);
            c=mix(c,skin,lid*rolling*zoom);
            float gleam=edge(length(vec2(dx+.001,dy-.001)),.0016);
            c+=vec3(.146,.132,.117)*gleam*(1.-attention.z)*zoom;
        }
        smoothness=mix(smoothness,.683,face);
    }
    vec3 balance=outfit==3?vec3(.622,.487,.428):vec3(.933,.837,.777);
    if(outfit==2)balance=vec3(.839,.742,.672);
    balance*=mix(.862,1.084,persona.z);
    float cheek_shadow=smoothstep(.057,.095,x)*(1.-smoothstep(1.76,1.82,y))*head;
    float blush=edge(x-.052,.022)*edge(y-1.724,.017)*smoothstep(.045,.092,p.z);
    balance*=1.-.117*cheek_shadow+(.049*fleck+.065*pore)*zoom;
    balance*=vec3(1.,1.-.084*blush,1.-.06*blush);
    c*=mix(vec3(1.),balance,complexion);
    ALBEDO=clamp(c,vec3(.0),vec3(.941));
    vec3 detail_map=texture(detail,UV,-.395*zoom).rgb;
    detail_map.xy+=vec2(fleck,twill)*cloth*.062*zoom;
    NORMAL_MAP=detail_map;
    NORMAL_MAP_DEPTH=.942;
    ROUGHNESS=mix(smoothness,.896,cloth)-wet*.157;
    SPECULAR=.283-.114*cloth-.096*complexion;
}
