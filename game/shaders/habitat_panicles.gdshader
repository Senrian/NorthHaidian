shader_type spatial;
#include "res://shaders/habitat_contact.gdshaderinc"
render_mode cull_disabled, diffuse_burley, depth_draw_opaque;
uniform vec3 eye;
uniform float wet;
uniform float season;
uniform bool lakeside=false;
uniform int habitat; // rice, green reeds, late reeds or bulrushes
varying float sun;
varying float eye_distance;
varying float seed;
varying vec3 dye;
varying float leaf;
varying float plant_y;

void vertex() {
    vec3 root=MODEL_MATRIX[3].xyz;
    vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    float d=distance(root,eye);
    eye_distance=d;
    seed=fract(dot(root.xz,vec2(.1635,.2211)));
    float coverage=habitat==3?1.-smoothstep(23.,31.,d):1.;
    if(lakeside)coverage=1.-smoothstep(66.,104.,d);
    if(coverage<.001){
        VERTEX=vec3(0.);
    } else {
        VERTEX*=coverage;
        if(habitat==0){
            vec3 tuft=(MODEL_MATRIX*vec4(UV2.x,0.,UV2.y,1.)).xyz;
            vec3 seeds=fract(tuft.xzx*vec3(.1031,.103,.0973));
            seeds+=dot(seeds,seeds.zyx+33.33);
            vec3 growth=fract((seeds.xxy+seeds.yzz)*seeds.zyx);
            float rise=smoothstep(.0,.91,VERTEX.y);
            float turn=.64*(growth.y-.5);
            mat2 fan=mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)));
            VERTEX.xz=UV2+fan*(VERTEX.xz-UV2)+(growth.xy-.5)*(.116+.211*rise*rise);
            VERTEX.y*=.898+.236*growth.z;
            NORMAL.xz=fan*NORMAL.xz;
            seed=mix(seed,growth.x,.682);
        }
        float h=clamp(VERTEX.y*(habitat==0?1.03:habitat==3?.837:.586),.0,1.);
        plant_y=h;
        float wave=sin(dot(p.xz,vec2(.318,.536))+TIME*(1.85+.641*wet));
        float breeze=wave+.43*sin(dot(p.xz,vec2(1.26,-.613))+p.y*.368+TIME*2.46)
                         +.16*sin(seed*15.+p.y*2.61+TIME*3.29);
        vec2 displacement=vec2(1.,.47)*breeze*h*h*(habitat==0?.067:.096);
        if(stem_path[0].z>0.){
            vec3 base=(MODEL_MATRIX*vec4(UV2.x,.0,UV2.y,1.)).xyz;
            vec3 contact=stem_contact(base,habitat==0?.137:.183);
            float height=max(.0,VERTEX.y)*length(MODEL_MATRIX[1].xyz);
            float flexible=habitat==0?.938:.641;
            displacement+=contact.xy*height*flexible*(.41+.59*h);
            VERTEX.y*=1.-flexible*.563*contact.z*contact.z*h;
        }
        // Convert the common wind vector to local coordinates before bending.
        VERTEX.x+=dot(displacement,MODEL_MATRIX[0].xz)/max(.08,dot(MODEL_MATRIX[0].xyz,MODEL_MATRIX[0].xyz));
        VERTEX.z+=dot(displacement,MODEL_MATRIX[2].xz)/max(.08,dot(MODEL_MATRIX[2].xyz,MODEL_MATRIX[2].xyz));
        VERTEX.y*=1.-.008*breeze*breeze;
        float local=sin(p.x*.27+p.z*.412)+sin(p.z*.55-p.x*.166);
        sun=(.178+.632*sqrt(h)+.17*h)*(.918+.132*seed+.083*local+.052*wave);
        if(habitat==3) sun*=INSTANCE_CUSTOM.x;
        dye=COLOR.rgb;
        leaf=COLOR.a;
        if(habitat==0){
            // Less light reaches the bases. The tips bleach at unequal rates.
            float dry=smoothstep(.08,.94,.51*seed+.33*h+.18*local);
            float pale=leaf>.86?.48:.23;
            dye*=mix(vec3(.75,.88,.69),vec3(1.19,1.04,.89),dry);
            dye=mix(dye,vec3(.399,.264,.073),.188*dry*pale*h);
            sun*=.417+.633*smoothstep(.082,.863,h);
        }
        if(lakeside){
            // In a bank of reeds some panicles are still green or coppery,
            // while others have bleached. Keep entire clumps in one phase.
            float dry=INSTANCE_CUSTOM.y;
            float ripe=clamp(.694*dry+.148*local+.199*seed+(habitat==2?.134:.0),.0,1.);
            vec3 stems=mix(vec3(.389,.622,.479),vec3(.879,.691,.437),ripe);
            vec3 papery=mix(vec3(.412,.308,.236),vec3(.994,.877,.694),ripe);
            dye*=leaf>.36 && leaf<.61?papery:stems;
            sun*=.779+.129*INSTANCE_CUSTOM.x;
        }
    }
}
void fragment(){
    vec3 col=dye;
    float x=abs(UV.x);
    float y=UV.y;
    float edge=smoothstep(0.,1.,x);
    float sharp=1.-smoothstep(4.,16.,eye_distance);
    if(leaf>.86){
        // Longitudinal fibres between the vein and both thin edges.
        float veins=sin(34.*x+y*.92)+sin(16.*x-y*.63);
        float line=1.-smoothstep(.018,.123,x);
        col*=.938+.12*edge+sharp*(.049*veins+.247*line);
        float old=season*.52+.08*seed;
        vec3 gold=dot(col,vec3(.23,.695,.075))*vec3(1.31,.992,.487);
        col=mix(col,gold,old);
    }else if(leaf>.62){
        // Two offset ranks of rice grains hang from a narrow central stem.
        // Fade their relief where a grain no longer covers two pixels.
        float grains=y*(14.9+1.8*seed)+.219*sin(y*7.+seed*4.)-.384*x+.488*step(.0,UV.x);
        float detail=sharp*(1.-smoothstep(.176,.726,fwidth(grains)));
        float kernel=sin(floor(grains)*4.749+seed*77.);
        float axial=fract(grains)-.5;
        vec2 hull=vec2((x-.494+.079*axial)*1.97,axial*1.89);
        float bulge=dot(hull,hull)-.084*kernel;
        float margin=.892+.101*sin(grains*5.391+seed*25.);
        if(sharp>.006 && x>mix(1.,margin,sharp*(1.-detail)))discard;
        if(x>.108 && bulge>mix(2.247,1.021,detail))discard;
        float bevel=1.-smoothstep(.17,1.081,bulge);
        float ridge=1.-smoothstep(.027,.171,abs(hull.x+.118));
        float centre=1.-smoothstep(.027,.154,x);
        float pigment=.562+.512*bevel+.163*ridge-.209*axial+.113*kernel+.232*centre;
        col*=mix(vec3(.979,.947,.923),vec3(1.125,.976,.814)*pigment,detail);
    }else if(leaf>.38){
        float t=(y+.22*x)*156.+seed*27.5+UV.x*2.;
        float tuft=sin(t)+.47*sin(t*1.954)+.348*sin(t*3.115);
        float noisy=.77+tuft*.179;
        if(sharp>.005 && x>mix(1.,noisy,sharp))discard;
        col*=.98+sharp*(tuft*.148+.205*x);
    }else{
        float fibre=sin(UV.x*47.+y*89.)*sin(y*144.-UV.x*51.);
        col*=.82+.23*y+.29*fibre*sharp;
    }
    if(!FRONT_FACING)NORMAL=-NORMAL;
    vec3 up=mat3(VIEW_MATRIX)*vec3(0.,1.,0.);
    NORMAL=normalize(mix(NORMAL,up,leaf>.38?.622:.366));
    ALBEDO=col*sun*(1.-wet*.224);
    BACKLIGHT=ALBEDO*(.127+.243*plant_y)*(1.-wet*.263);
    ROUGHNESS=.883-.211*wet;
    SPECULAR=.137+.171*wet;
}
