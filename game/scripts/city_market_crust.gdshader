shader_type spatial;
render_mode specular_schlick_ggx;

uniform sampler2D noise_map: repeat_enable, filter_linear_mipmap;
varying vec3 pastry;
varying float batch;
void vertex(){
    vec2 origin=MODEL_MATRIX[3].xz;
    batch=fract(origin.x*.557+origin.y*.911);
    pastry=VERTEX;
    // Scored rolls baked on a flat tray. Keep the lower face on the tray.
    VERTEX.y=max(VERTEX.y,-.51);
    VERTEX.xz*=1.+.036*sin(6.*VERTEX.z+batch*47.)+.026*cos(8.*VERTEX.x+batch*16.);
}
void fragment(){
    vec2 pt=pastry.xz+vec2(.0,pastry.y*.53);
    vec2 coord=pt*vec2(.107,.077)+vec2(batch,batch*.311);
    vec3 detail=vec3(texture(noise_map,coord).r,texture(noise_map,coord*3.62).r,texture(noise_map,coord*8.71).r);
    float flour=clamp((detail.r+detail.g*.47+detail.b*.33-.925)*3.51,.0,1.);
    float seam=abs(fract((pastry.x+.186*pastry.z)*2.713+.126*(detail.g-.5))-.5);
    float fade=smoothstep(.39,.815,pastry.y);
    float line=(1.-smoothstep(.032,.146,seam))*fade;
    float toast=clamp(.13+.51*batch+.317*pastry.y+1.124*(detail.g-.53),.0,1.);
    vec3 crumb=mix(vec3(.742,.385,.116),vec3(.292,.068,.008),toast);
    crumb=mix(crumb,vec3(.891,.666,.375),.836*line+.241*flour);
    ALBEDO=crumb*(.818+.263*detail.b);
    ROUGHNESS=.61+.19*line+.168*flour;
    SPECULAR=.253;
}
