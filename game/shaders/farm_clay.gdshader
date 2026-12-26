shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D rough : repeat_enable, filter_linear_mipmap;
uniform float wet=0.;
varying vec3 p;
void vertex(){
    p=VERTEX;
}
void fragment(){
    // R is firing variation, G the clay body, B the tucked edge. A selects
    // a rolled tile, a slightly raised end seal or a pointed drip apron.
    float end_piece=1.-step(.79,COLOR.a);
    vec2 q=mix(vec2(p.x,p.z),vec2(p.x,-p.y),end_piece);
    vec2 uv=vec2(.874*q.x+.213*q.y,-.213*q.x+.874*q.y);
    vec3 field=texture(albedo,uv*.82).rgb;
    vec3 pores=texture(normal_tex,uv*2.32).xyz*2.-1.;
    float finish=texture(rough,uv*.98).r;
    float mineral=dot(field,vec3(.238,.68,.082));
    float dust=clamp(.87+min(.34,mineral*1.723),.77,1.21);
    float variation=1.+(COLOR.r-.5)*.348+(COLOR.g-.5)*.094;
    vec3 body=mix(vec3(.047,.052,.055),vec3(.067,.069,.065),COLOR.g);
    float wear=.0;
    float trickle=.0;
    float imprint=.0;
    float ao=1.;
    if(COLOR.a>.79){
        float crest=1.-smoothstep(.047,.351,abs(UV.x-.5));
        float joint=smoothstep(.013,.167,UV.y);
        float base=1.-smoothstep(.049,.325,abs(UV.x-.5));
        float shelter=.633+.367*joint;
        ao=(.708+.292*crest)*shelter*(1.-.37*COLOR.b);
        trickle=(1.-base)*clamp(.39+2.74*mineral,.0,1.);
        wear=.101*crest+.144*smoothstep(.854,.957,UV.y);
        // Small patches of lichen prefer a sheltered, damp channel.
        float growth=trickle*smoothstep(.066,.135,field.g+.069*pores.g)*smoothstep(1.77,3.88,abs(p.z));
        body=mix(body,vec3(.058,.071,.041),growth*.54);
    }else if(COLOR.a>.33){
        float r=length(UV);
        vec2 d=UV/max(.001,r);
        float c=d.x*d.x-d.y*d.y;
        c=2.*c*c-1.;
        c=2.*c*c-1.;
        float petal=1.-smoothstep(.075,.172,abs(r-.452-.099*c));
        float rim=1.-smoothstep(.026,.063,abs(r-.748));
        imprint=(petal*.61+rim)*(.83-.83*smoothstep(.062,.244,fwidth(r)));
        ao=.743+.178*rim+.079*petal;
        wear=.154*rim+.084*petal;
        body*=.91;
    }else{
        float border=1.-smoothstep(.034,.108,abs(UV.y-.748));
        trickle=1.-abs(UV.x);
        ao=.657+.221*smoothstep(.112,.834,UV.y);
        wear=.104*border;
        imprint=border*.436;
    }
    vec3 edge1=cross(dFdy(VERTEX),NORMAL);
    vec3 edge2=cross(NORMAL,dFdx(VERTEX));
    vec3 grain=edge1*dFdx(uv.x)+edge2*dFdy(uv.x);
    vec3 across=edge1*dFdx(uv.y)+edge2*dFdy(uv.y);
    float f=inversesqrt(max(1e-16,max(dot(grain,grain),dot(across,across))));
    vec3 stamp=edge1*dFdx(imprint)+edge2*dFdy(imprint);
    NORMAL=normalize(NORMAL+.406*(grain*pores.x-across*pores.y)*f-.00178*stamp*f);
    ALBEDO=body*variation*dust*(1.+wear)*mix(.511,1.,ao)*(1.-wet*(.141+.163*trickle));
    AO=ao;
    AO_LIGHT_AFFECT=.354;
    ROUGHNESS=clamp(.529+.397*finish-.122*wear-wet*(.17+.111*trickle),.348,.969);
    SPECULAR=.274+.079*wet;
}
