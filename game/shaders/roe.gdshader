shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
uniform float wet=0.;
uniform float autumn=0.;
uniform vec3 colour=vec3(1.);
// Coat phase, secondary fawn markings, winter grey, throat bib.
uniform vec4 markings=vec4(0.);
float hash(vec2 p){
    vec3 n=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
    n+=dot(n,n.yzx+33.33);
    return fract((n.x+n.y)*n.z);
}
float grain(vec2 p){
    vec2 i=floor(p), f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),
               mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
void fragment(){
    float part=UV2.x;
    vec3 base=pow(max(COLOR.rgb,vec3(0.)),vec3(2.176));
    float edge=clamp(dot(NORMAL,VIEW),0.,1.);
    ROUGHNESS=.84;
    SPECULAR=.194;
    if(part<2.5){
        if(part>1.5){
            // The rest-space coordinates travel with the skin and tendons.
            // Filter the short grain so tiny fibres never shimmer in the distance.
            vec2 p=UV;
            vec2 drift=vec2(grain(31.*p),grain(29.*p.yx-12.));
            vec2 stroke=mat2(vec2(.77,-.64),vec2(.64,.77))*p;
            stroke*=vec2(108.,649.);
            float blend=1.-smoothstep(1.31,5.5,length(fwidth(stroke)));
            float detail=grain(stroke+drift*3.9);
            vec2 local=p-vec2(.44,-.52)*UV2.y;
            float underfur=grain(14.91*p+vec2(markings.x,2.1));
            float throat=smoothstep(.403,.543,local.x)*(1.-smoothstep(.989,1.063,local.y))*smoothstep(.791,.948,local.y);
            float chest=throat*smoothstep(.02,.116,local.x-.315-.463*(local.y-.683)+.029*(underfur-.5));
            float mask=(1.-smoothstep(.373,.448,abs(local.x)))*smoothstep(.46,.515,local.y);
            base=mix(base,vec3(.844,.706,.48),COLOR.a*markings.y*mask);
            float flank=grain(p*3.87+markings.x);
            float stripe=mask*(1.-smoothstep(.041,.069,abs(UV2.y)))*smoothstep(.663,.811,local.y);
            base*=1.+chest*markings.w-.283*stripe-.183*(flank-.493);
            base*=.901+.094*drift.x+.097*underfur+blend*.292*(detail-.465);
            base*=1.-.124*wet;
            ROUGHNESS=.835-wet*.162;
            BACKLIGHT=base*.048;
            RIM=.101;
        } else {
            float tip=clamp(UV.y,0.,1.);
            base*=.887+.112*tip-.093*wet;
            BACKLIGHT=base*(.137+tip*.17);
            RIM=.151;
            ROUGHNESS=.765-wet*.125;
        }
        RIM_TINT=.802;
        float brown=dot(base,vec3(.35,.52,.13));
        base=mix(base,vec3(brown)*vec3(1.172,1.,.928),min(.673,autumn*.331+markings.z));
        base*=colour;
        NORMAL=normalize(NORMAL+VIEW*.029);
    } else if(part<3.5) {
        ROUGHNESS=.641;
        SPECULAR=.23;
    } else {
        ROUGHNESS=.149+.148*edge;
        SPECULAR=.606;
        if(part>4.5)EMISSION=base*.157;
    }
    ALBEDO=base;
}
