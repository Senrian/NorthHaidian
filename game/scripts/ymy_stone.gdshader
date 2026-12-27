shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Packed channels on the carved faces carry the block tone, weathering,
// earth fraction and soft contact occlusion. All texture mapping is metric.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grit : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grit_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D loam : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float wet = 0.;
uniform float autumn = 0.;
varying vec3 site;
varying vec3 outward;

void vertex(){
    site = VERTEX;
    outward = NORMAL;
}

vec3 stone(sampler2D atlas, vec3 p, vec3 wt){
    return texture(atlas,p.zy).rgb*wt.x
          +texture(atlas,p.xz).rgb*wt.y
          +texture(atlas,p.xy).rgb*wt.z;
}

vec3 bumps(sampler2D atlas, vec3 p, vec3 wt){
    vec2 side=texture(atlas,p.zy).xy-vec2(.5);
    vec2 top=texture(atlas,p.xz).xy-vec2(.5);
    vec2 face=texture(atlas,p.xy).xy-vec2(.5);
    return vec3(.0,side.y,side.x)*wt.x+vec3(top.x,.0,top.y)*wt.y+vec3(face.xy,.0)*wt.z;
}

void fragment(){
    vec3 n=normalize(outward);
    vec3 wt=pow(abs(n),vec3(4.5));
    wt/=max(.0001,wt.x+wt.y+wt.z);
    float earth=clamp(UV2.x,0.,1.);
    float cavity=clamp(UV2.y,.193,1.);
    float eye=length(VERTEX);
    float close=1.-smoothstep(24.,68.,eye);
    vec3 p=site;
    vec3 sand=stone(grain,p*.621,wt);
    vec3 chips=stone(grit,p*1.427+vec3(.37,.96,.256),wt);
    vec3 broad=stone(loam,p*.237+vec3(.372,.513,.221),wt);
    vec3 smudges=stone(grain,p*vec3(.887,.189,.735)+vec3(5.8,-.57,.3),wt);
    float dust=dot(sand,vec3(.362,.517,.121));
    float pits=dot(chips,vec3(.326,.574,.1));
    float iron=dot(broad,vec3(.245,.544,.211));
    float gray=(smudges.r+smudges.g)*.5;
    float foot=1.-smoothstep(.04,.75,p.y);
    float watermarks=smoothstep(.456,.565,.521*gray+.479*dust);
    float raw=clamp(UV.y+.21*foot+.28*(1.-cavity)+.091*(1.-n.y),0.,1.);
    float occluded=clamp((1.-cavity)*1.15+(.41-pits)*.34,0.,1.);
    float age=clamp(.766*raw+.87*(.458-gray)+.227*(.41-iron)+.284*occluded,0.,1.);
    // Warm marble in the grain, an iron crust in damp undercuts and a much
    // darker lichen at the contact line. Keep light on polished edges.
    vec3 calcite=mix(vec3(.82,.763,.658),vec3(.438,.361,.281),age);
    calcite=mix(calcite,vec3(.56,.548,.512),.158*watermarks);
    float wear=clamp((dust-.452)*2.29+(pits-.452)*.613+(.29-iron)*.12,-.44,.343);
    calcite*=1.+wear;
    float seams=smoothstep(.11,.263,abs(pits-.437))*.353;
    float silt=.878+.312*iron+.174*(pits-.46);
    vec3 clay=vec3(.236,.153,.092)*silt*(.53+1.2*broad.rgb);
    // Exposed cores at Yuanying Guan and Xieqiqu. Powdered lime and the
    // retained masonry are separate from plain soil in the dry basin.
    if(UV2.x>.902 && UV2.x<1.664){
        vec3 wash=stone(loam,p*vec3(.492,.109,.561)+vec3(.082,.636,2.157),wt);
        vec3 aggregate=stone(grit,p*3.157+vec3(.4,.783,.512),wt);
        float run=dot(wash,vec3(.274,.552,.174));
        float grit0=dot(aggregate,vec3(.257,.632,.111));
        float soot=smoothstep(.363,.596,.493*run+.221*gray+.286*iron);
        float bleach=smoothstep(.322,.557,.577*gray+.247*iron+.176*dust);
        float cavity0=1.-smoothstep(.17,.393,.614*grit0+.386*pits);
        // Short, offset remnants of tamped lifts. The old continuous wave
        // bands have been lost where the rain opened up the lime matrix.
        float height=p.y*6.581+.336*(gray-.452)+.308*(iron-.392);
        float lift=1.-smoothstep(.016,.059+.57*fwidth(height),abs(fract(height)-.5));
        lift*=smoothstep(.417,.628,run)*(1.-smoothstep(.18,.55,fwidth(height)));
        vec3 plaster=mix(vec3(.174,.163,.147),vec3(.438,.401,.348),bleach);
        plaster=mix(plaster,vec3(.113,.107,.096),soot*.547+.13*foot);
        float kind=UV2.x;
        if(kind>1.147){
            // Limestone flakes, fieldstone and narrow blue brick headers.
            vec3 spall=kind>1.417?vec3(.237,.233,.225):
                       (kind>1.292?vec3(.377,.309,.238):vec3(.524,.496,.431));
            plaster=mix(spall,plaster,.203+.289*age);
            lift*=.17;
        }
        float lime=clamp(.56*wear+.816*(grit0-.397)+.297*(pits-.412),-.35,.449);
        clay=plaster*(1.+lime)*(1.-.073*lift-.46*cavity0);
        clay=mix(clay,vec3(.064,.076,.034),.119*foot*(1.-soot));
    }
    vec3 color=mix(calcite,clay,earth);
    float verdigris=smoothstep(.62,.829,(.39-iron)*.554+age*.617+max(n.y,.0)*.135+occluded*.162+foot*.23);
    color=mix(color,vec3(.094,.107,.049)*(.89+.347*pits),verdigris*(.57-.19*autumn));
    color*=max(.021,UV.x*UV.x)*mix(.386,1.,cavity)*(1.-seams*raw*.658);
    vec3 grain_normal=bumps(grain_n,p*.621,wt)*.583;
    vec3 pore_normal=bumps(grit_n,p*1.427+vec3(.37,.96,.256),wt);
    vec3 perturb=grain_normal+pore_normal*(.316+.47*earth+.207*age);
    vec3 worn=normalize(n+perturb*(.207+.793*close));
    NORMAL=normalize(mat3(VIEW_MATRIX)*worn);
    float damp=wet*(.64+.31*n.y+.11*occluded);
    ALBEDO=clamp(color*(1.-damp*.257),vec3(.001),vec3(.918));
    ROUGHNESS=clamp(.718+.182*raw+.074*earth-.364*damp+.12*(pits-.431),.315,.978);
    SPECULAR=.254+.171*damp;
    if(UV2.x>1.67){
        vec3 mahogany=mix(vec3(.135,.049,.023),vec3(.037,.018,.013),clamp(UV.y,0.,1.));
        ALBEDO=mahogany*(.574+.91*pits)*UV.x;
        ROUGHNESS=.659-.32*damp;
        METALLIC=.214;
        SPECULAR=.372;
    }
    AO=clamp(.266+.733*cavity,.39,1.);
    AO_LIGHT_AFFECT=.227;
}
