shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float passage = 1.;
instance uniform vec3 plumage = vec3(1.);

void fragment() {
    // Dither only at the edge of the active sky, never turn a bird translucent.
    if(passage < .999){
        float threshold = fract(52.982 * fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))));
        if (threshold > passage) discard;
    }
    if (!FRONT_FACING) NORMAL=-NORMAL;
    vec3 tint = pow(max(COLOR.rgb,vec3(.0)),vec3(2.19)) * plumage;
    float kind = UV2.x;
    float seed = UV2.y;
    float rough=.786;
    if(kind>.5 && kind<1.5){
        // The shaft and the two fields of barbs share a curled vane.
        float u = abs(UV.x);
        float mid = 1.-smoothstep(.009,.052+fwidth(UV.x)*.28,u);
        float phase = (UV.y-u*.102+.009*sin(UV.y*11.+seed*9.))*194.;
        float detail = 1.-smoothstep(1.1,3.8,fwidth(phase));
        float dry = dot(tint,vec3(.38,.51,.11));
        tint = mix(tint,tint*vec3(.916,.954,1.091),.25+.47*seed);
        tint *= .993 + .052*cos(phase)*detail + .168*mid - .085*u;
        tint += vec3(.036,.029,.019)*mid*detail;
        BACKLIGHT = tint*(.124+.18*u+.096*dry);
        rough = .718+.045*seed;
        RIM=.112;
        RIM_TINT=.57;
    } else if (kind>1.5 && kind<2.5) {
        float pile = UV.y*882. + 23.*sin(UV.x*17.);
        tint *= 1.+.036*sin(pile)*(1.-smoothstep(.81,3.53,fwidth(pile)));
        RIM=.136;
        RIM_TINT=.81;
    } else if(kind>3.5) {
        rough=.154;
    } else if(kind>2.5){
        rough=.456;
    }
    ALBEDO=tint;
    ROUGHNESS=rough;
    SPECULAR=kind>3.5?.54:.192;
}
