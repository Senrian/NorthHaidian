shader_type spatial;
#include "res://shaders/autumn.gdshaderinc"
uniform float wet=0.;
uniform float season=0.;

// Metre-space mapping keeps the stone courses aligned across mesh batches.
// 0 asphalt, 1 sidewalk, 2 cut stone, 3 traffic paint, 4 parking bays.
uniform int finish;
uniform sampler2D aggregate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weather : filter_linear_mipmap, repeat_enable;
uniform float span;
uniform vec3 tint;
varying vec3 p;
varying vec3 n;

void vertex() {
    p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
float rand(vec2 v) {
    vec3 r=fract(v.xyx*vec3(.1031,.1017,.0973));
    r+=dot(r,r.yzx+21.39);
    return fract((r.x+r.y)*r.z);
}

void fragment() {
    vec2 pos=p.xz;
    vec2 tc=pos/span;
    vec3 rock=texture(aggregate,tc).rgb;
    vec2 grain=texture(relief,tc).rg*2.-1.;
    vec2 sw=vec2(.79*pos.x+.61*pos.y,.79*pos.y-.61*pos.x);
    float macro=texture(weather,sw/50.).r;
    float patches=texture(weather,pos/13.7).r;
    float grime=texture(weather,sw/2.95).r;
    float stain=.51*macro+.32*patches+.17*grime;
    float damp=smoothstep(.546,.717,stain);
    float film=smoothstep(.641,.663,stain+.026*(grime-.5));
    float grit=clamp(rock.g*5.,.0,1.);
    float polish=0.;
    vec3 albedo=rock*tint;
    float rough=.74;
    if (finish==0 || finish==4) {
        // Recover the narrow dimension of a road slab from the UV Jacobian.
        // Joining streets keep the same aggregate texture in the overlap.
        vec2 du=dFdx(UV);
        vec2 dv=dFdy(UV);
        float det=max(abs(du.x*dv.y-du.y*dv.x),1e-12);
        vec2 dims=vec2(length(dFdx(VERTEX)*dv.y-dFdy(VERTEX)*du.y),
                       length(dFdy(VERTEX)*du.x-dFdx(VERTEX)*dv.x))/det;
        float across=dims.x<dims.y ? UV.x : UV.y;
        float width=clamp(round(min(dims.x,dims.y)*2.)*.5,1.,64.);
        float offset=abs(across-.5)*width;
        float edge=width*.5-offset;
        float lanes=width>19. ? 3. : (width>13. ? 2. : 1.);
        float spacing=(width*.5-.47)/lanes;
        float axis=abs(fract(offset/spacing)-.5)*spacing;
        float track=abs(axis-.79+.112*(patches-.5)+.031*(grime-.5));
        polish=(1.-smoothstep(.047,.45,track))*smoothstep(.3,.9,edge);
        if (finish==4) polish=1.-smoothstep(.06,.34,abs(offset-.79));
        float dust=(1.-smoothstep(.04,.87,edge))*grime;
        vec3 second=texture(aggregate,sw/2.13).rgb;
        albedo=mix(rock,second,.22)*tint;
        albedo*=1.-polish*(.11+.19*macro);
        albedo=mix(albedo,vec3(.148,.126,.093),dust*.71);
        rough=.8-.215*polish+.08*(.5-grit);
    } else if (finish==3) {
        float chipped=smoothstep(.49,.85,grime*.5+patches*.3+grit*.26);
        float outdoor=step(p.y,.135)*step(.8,n.y);
        albedo=mix(tint,rock*.67,outdoor*(.077+.72*chipped));
        rough=.68;
        damp*=outdoor;
        film*=outdoor;
    } else {
        // Preserve the photographed joints while neutralising the ochre cast.
        vec3 grey=vec3(dot(rock,vec3(.275,.62,.105)));
        albedo=mix(rock,grey,.79)*tint;
        if (finish==2) {
            vec2 tile=pos*(6./span);
            float piece=rand(floor(tile));
            float course=step(.98,fract((tile.x+.5)/16.));
            albedo*=.88+.245*piece;
            albedo*=1.-.21*course;
            polish=.25*piece+.28*patches;
        }
        rough=.716-.125*polish+.12*(.5-grime);
    }
    if(wet>.001){
        damp=mix(damp,.84+.16*damp,wet);
        film=mix(film,smoothstep(.46,.54,stain+.013*grime),wet);
        rough*=1.-.313*wet;
    }
    float weathering=.86+.34*(macro-.5)+.2*patches+.11*grime;
    float drying=1.-smoothstep(12.,85.,distance(p,CAMERA_POSITION_WORLD));
    film*=drying;
    ALBEDO=albedo*weathering*(1.-.315*damp-.117*film);
    if(season>.5 && finish!=3 && n.y>.85){
        float drift=smoothstep(.425,.733,.31*macro+.46*patches+.37*grime);
        float coverage=(.057+.658*drift)*(finish==0?.26:1.);
        ALBEDO=scatter_litter(ALBEDO,pos,coverage,distance(p,CAMERA_POSITION_WORLD));
    }
    ROUGHNESS=mix(max(.32,rough-.2*damp),.109+.036*grime,film);
    SPECULAR=.43+.16*film;
    float bump=(finish==3?.34:.85)*(1.-.925*film);
    vec3 normal=normalize(n+vec3(grain.x,0.,-grain.y)*bump*max(0.,n.y));
    NORMAL=normalize((VIEW_MATRIX*vec4(normal,0.)).xyz);
}
