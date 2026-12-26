shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D slate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slate_norm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D forest : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D current_map : filter_linear_mipmap, repeat_enable;
uniform float rain = 0.;
uniform float autumn = 0.;
varying vec3 stone_pos;
varying vec3 stone_normal;

void vertex() {
    stone_pos=VERTEX;
    stone_normal=NORMAL;
}

void fragment() {
    // The same bedding planes continue around corners. Project the grain
    // from three directions to keep it intact on both aprons and walls.
    vec3 n=normalize(stone_normal);
    vec3 weight=pow(abs(n),vec3(4.));
    weight/=max(.001,dot(weight,vec3(1.)));
    vec2 q=stone_pos.xy+stone_pos.z*vec2(.426,-.283);
    float patchiness=texture(current_map,q*.081).b;
    float flakes=texture(current_map,q*.514).b;
    vec3 p=stone_pos*vec3(.241,.294,.268);
    p.y+=p.x*.156+p.z*.102+.137*patchiness;
    vec3 rock=texture(slate,p.zy).rgb*weight.x+
        texture(slate,p.xz).rgb*weight.y+texture(slate,p.xy).rgb*weight.z;
    vec2 n1=texture(slate_norm,p.zy).rg-.5;
    vec2 n2=texture(slate_norm,p.xz).rg-.5;
    vec2 n3=texture(slate_norm,p.xy).rg-.5;
    vec3 grain=vec3(.0,n1.y,n1.x)*weight.x+vec3(n2.x,.0,n2.y)*weight.y+
        vec3(n3.xy,.0)*weight.z;
    vec2 close_uv=q*.926+vec2(patchiness,flakes)*.027;
    vec2 pores=texture(slate_norm,close_uv).rg-.5;
    grain+=vec3(pores.x,pores.y*(1.-weight.y),pores.y*weight.y)*.368;
    float bedding=stone_pos.y+.125*stone_pos.x+.063*stone_pos.z+.29*patchiness+.092*flakes;
    float vein=smoothstep(.914,.999,sin(bedding*6.37+sin(1.148*bedding)));
    float split=pow(max(.0,sin(bedding*3.3-1.414)),32.);
    vec3 ore=rock*vec3(.785,.881,.886)*(.778+.313*patchiness+.145*flakes+.168*vein-.337*split);
    float station=abs(stone_pos.x+.873+(patchiness-.5)*1.36);
    float runoff=(1.-smoothstep(1.68,4.42,station))*(1.-smoothstep(9.,10.,stone_pos.y));
    float spray=(1.-smoothstep(1.,4.,stone_pos.y))*smoothstep(-32.,-25.,stone_pos.z);
    float waterline=1.-smoothstep(-.132,.252,stone_pos.y+.082*(flakes-.42));
    float damp=clamp(.86*runoff+.215*spray+waterline+.536*rain,.0,1.);
    float growth=smoothstep(.553,.975,.487*max(.0,n.y)+.546*patchiness+.376*flakes+.249*damp-.313*waterline);
    vec3 moss=texture(forest,q*.333+patchiness*.067).rgb;
    vec3 foliage=mix(vec3(.233,.389,.12),vec3(.371,.291,.082),.83*autumn);
    vec3 patina=moss*foliage*(.564+.886*flakes);
    NORMAL=normalize(mat3(VIEW_MATRIX)*normalize(n+(grain-n*dot(grain,n))*1.223));
    ALBEDO=mix(ore,patina,growth*.834)*(1.-.552*damp);
    AO=.664+.237*patchiness+.087*flakes-.126*split;
    ROUGHNESS=.818-.521*damp+.114*growth-.043*flakes;
    SPECULAR=.217+.247*damp-.169*growth;
}
