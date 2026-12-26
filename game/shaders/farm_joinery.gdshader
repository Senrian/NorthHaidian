shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rough : repeat_enable, filter_linear_mipmap;
uniform int finish=0;
uniform float wet=0.;
varying vec3 p;
varying vec3 axes;
void vertex(){
    p=VERTEX;
    axes=abs(NORMAL);
}
void fragment(){
    // Grain runs along the mortise, never across an upright. The merged
    // door leaves retain leaf-local coordinates as they swing inward.
    bool crosspiece=finish==0||finish==4||finish==5;
    bool hinge=finish==3||finish==4;
    bool column=finish==2;
    vec2 uv=vec2(axes.x>axes.z ? p.z : p.x,-p.y);
    if(crosspiece){
        uv=vec2(axes.y>axes.z ? p.z : -p.y,p.x);
        if(axes.x>.811)uv=vec2(p.z,-p.y);
    }
    if(column){
        float centre=sign(p.x)*(abs(p.x)<4.4 ? 2.34 : 6.491);
        vec2 d=p.xz-vec2(centre,3.359);
        uv=vec2(atan(d.x,d.y)*.15915494,-p.y*.517);
    }else{
        uv*=vec2(1.68,.629);
    }
    float side=step(.0,p.x);
    uv+=vec2(.141,.381)*side;
    vec3 plank=texture(albedo,uv).rgb;
    vec3 grain=texture(normal_tex,uv).rgb*2.-1.;
    float tooth=texture(rough,uv).r;
    float timber=clamp(dot(plank,vec3(.274,.53,.196)),.004,.493);
    vec2 wash_uv=vec2(uv.x*.492,uv.y*1.54);
    float wash=clamp(.49+4.013*(texture(rough,wash_uv+vec2(.619,.431)).r-.5),.073,.94);
    float nicks=clamp(.473+7.837*(texture(rough,uv*2.49+vec2(.117,.694)).r-.5),.0,1.);
    bool bench=finish==0&&p.y<.873&&p.z>2.918;
    float y=p.y-(hinge ? .0 : .337);
    float height=y-(column ? .424 : .0);
    float below=1.-smoothstep(.016,.307,height-.077*wash);
    float cheek=abs(p.x);
    float border=min(abs(cheek-.054),abs(cheek-.989));
    float arris=1.-smoothstep(.001,.017,border);
    float touch=1.-smoothstep(.063,.208,length((vec2(cheek,y)-vec2(.871,1.013))*vec2(1.,.817)));
    float rub=exp(-abs(y-1.013)*2.83);
    float residue=clamp(.593*wash+.191*nicks+.212*tooth+.139*grain.x,.0,1.);
    float restored=hinge ? touch*.84+arris*.31 : (column ? .467*rub : .0);
    if(bench)restored=.623*(1.-smoothstep(.21,1.32,abs(abs(p.x)-4.464)))*axes.y;
    float worn=smoothstep(.623,.883,residue+below*.165+restored*.135)*(.19+.35*below+.311*restored);
    float weather=clamp((1.-smoothstep(.0,.431,height))*.628+below*.242,.0,1.);
    float shade=.98;
    vec3 base=vec3(.102,.032,.016);
    if(column){
        base=vec3(.139,.028,.014);
        shade=.91-.118*(1.-smoothstep(.338,.818,y))-.183*smoothstep(2.21,2.775,y);
        worn*=.638;
    }else if(hinge){
        base=finish==3 ? vec3(.157,.046,.023) : vec3(.114,.032,.014);
        // Slightly raised grain and an old line of polish at knocker height.
        shade=.944-.184*below-.148*smoothstep(2.116,2.423,y);
        if(finish==3){
            // Cast a narrow diffuse shadow into the recessed solid panels.
            // The muntins themselves project 36 mm from the old boards.
            float vertical=abs(fract((cheek-.52)/.119+.5)-.5)*.119;
            float horizontal=abs(fract((y-.916)/.294+.5)-.5)*.294;
            float inset=(1.-smoothstep(.031,.041,abs(p.z)))*step(.086,cheek)*(1.-step(.951,cheek));
            float recessed=step(.763,y)*(1.-step(2.284,y));
            float recess_shadow=(1.-smoothstep(.013,.046,min(vertical,horizontal)))*recessed;
            float join=abs(fract((cheek-.071)*5.598)-.5);
            float edge=1.-smoothstep(.0,.025,join);
            float groove=1.-smoothstep(.012,.047,min(abs(cheek-.091),abs(cheek-.953)));
            shade*=1.-inset*(.084+.237*edge+.253*recess_shadow+.157*groove);
            base*=1.-inset*(.064+.23*recessed);
            float raised=(1.-inset)*recessed*step(.091,cheek)*(1.-step(.946,cheek));
            restored+=raised*.26;
            base*=1.+raised*.18*smoothstep(.011,.021,vertical);
            shade*=1.-.257*(1.-axes.z)*raised;
        }
    }else if(finish==5){
        base=vec3(.169,.046,.019);
    }else{
        // Sill, cross-rail and underside of the wall plate gather dust.
        shade=.948-.231*smoothstep(2.63,3.38,p.y)-.15*below;
        if(finish==1)base=vec3(.114,.036,.017);
    }
    if(bench){
        base=vec3(.147,.074,.039);
        shade*=.732+.287*smoothstep(.711,.744,p.y);
    }
    float patina=clamp(.612+2.843*timber,.584,1.42);
    base*=mix(1.,patina,column ? .547 : .911);
    base=mix(base,plank*vec3(1.21,.922,.701),worn);
    base*=shade*(.928+.131*wash)*(1.-.161*weather);
    if(finish==0&&p.z>3.278&&p.z<3.443&&p.y>2.751&&p.y<3.312){
        // Traces of green lacquer on the undersides of the pierced braces.
        float retained=.613*(1.-smoothstep(.429,.886,residue));
        base=mix(base,vec3(.027,.061,.052)*patina,retained);
    }
    if(finish==5){
        // Thin surviving edges of an old painted border, following the
        // two actual lintel bays. Pigment is abraded, inset at the ends.
        vec2 loc=vec2(abs(cheek-(cheek<4.48 ? 3.456 : 5.496)),abs(p.y-3.089));
        float lip=.124-.036*smoothstep(.681,.794,loc.x)-.061*smoothstep(.831,.913,loc.x);
        float boundary=max(loc.y-lip,loc.x-.938);
        float aa=max(.002,fwidth(boundary)*.621);
        float line=1.-smoothstep(.003,.004+aa,abs(boundary+.013));
        float stroke=1.-smoothstep(.001,.002+aa,abs(boundary-.005));
        float old=clamp(.73+.181*grain.x+.472*(.5-nicks)+.731*(.5-wash),.08,.95);
        float exposed=1.-smoothstep(.006,.042,aa);
        base*=.692+.244*(1.-smoothstep(.794,.994,loc.x));
        base=mix(base,vec3(.022,.065,.066)*patina,smoothstep(-aa,aa,boundary)*old);
        base=mix(base,vec3(.351,.215,.09),old*(line*.75+stroke*.62)*exposed);
    }
    float open_air=hinge ? .0 : step(2.33,p.z);
    float damp=wet*open_air*(.09+.35*weather+(column ? .133 : .0));
    if(finish==6){
        float oxide=smoothstep(.681,.919,residue+.111*grain.y);
        base=mix(vec3(.399,.207,.064)*(.764+1.883*timber),vec3(.066,.086,.059),oxide*.527);
        METALLIC=.811;
        ROUGHNESS=.337+.164*wash-.169*restored;
        worn=.0;
    }else{
        float polish=(column ? .347 : .468)+.231*tooth+.17*worn-.142*restored;
        ROUGHNESS=clamp(polish-.209*damp,.237,.879);
    }
    vec3 dp1=dFdx(VERTEX),dp2=dFdy(VERTEX);
    vec2 duv1=dFdx(uv),duv2=dFdy(uv);
    vec3 edge1=cross(dp2,NORMAL),edge2=cross(NORMAL,dp1);
    vec3 T=edge1*duv1.x+edge2*duv2.x;
    vec3 B=edge1*duv1.y+edge2*duv2.y;
    float f=inversesqrt(max(1e-16,max(dot(T,T),dot(B,B))));
    float relief=finish==6 ? .136 : (column ? .213 : .529);
    NORMAL=normalize(NORMAL+(relief+.469*worn)*(T*grain.x-B*grain.y)*f);
    ALBEDO=base*(1.-.207*damp);
    AO=clamp(shade,.411,1.);
    SPECULAR=column ? .377 : .311;
}
