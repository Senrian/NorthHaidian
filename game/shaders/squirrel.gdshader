shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// The raised guard fibres are skinned with the underlying coat. Backlit
// edges pick up the warm light while the undercoat stays relatively matte.
uniform float damp=0.;
uniform vec3 pelage=vec3(1.);
void fragment() {
    vec3 base=pow(max(COLOR.rgb,vec3(.0)),vec3(2.17));
    float part=UV2.x;
    ROUGHNESS=.806;
    SPECULAR=.19;
    if(part<2.5) {
        base*=pelage*vec3(.872,.892,.926);
        if(part<1.5){
            float tip=clamp(UV.y,0.,1.);
            base*=.91+.126*tip;
            BACKLIGHT=base*(.112+.221*tip);
            RIM=.159;
        } else {
            float grain=(UV.x*2.89-UV.y*.676)*867.+sin(UV.y*346.+UV.x*131.)*2.8;
            float coat=sin(grain)+.51*cos(grain*1.333+UV2.y*13.);
            base*=.982+.091*coat*(1.-smoothstep(1.2,4.,fwidth(grain)));
            RIM=.074;
        }
        RIM_TINT=.76;
        ROUGHNESS=.83-damp*.11;
        base*=1.-damp*.14;
        // The hair sheets face in many directions. Their normals follow
        // the mammal's surface on both faces, independent of strip winding.
        NORMAL=normalize(NORMAL+VIEW*.061);
    } else if(part<3.5) {
        base*=vec3(.787,.821,.873);
        ROUGHNESS=.714;
        SPECULAR=.282;
    } else {
        ROUGHNESS=.149;
        SPECULAR=.625;
        if(part>4.5)EMISSION=base*.279;
    }
    ALBEDO=base;
}
