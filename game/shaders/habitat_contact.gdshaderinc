// The first two entries bound the stroke. The rest contain world-space
// contact points in chronological order, with signed spring response in w.
uniform vec4 stem_path[10];

// xy is lateral and forward displacement in the ground plane. z is the
// amount of vertical folding, evaluated only for live, flexible tissue.
vec3 stem_contact(vec3 anchor,float extra){
    vec4 bounds=stem_path[0];
    vec2 delta=anchor.xz-bounds.xy;
    if (bounds.z<=0. || dot(delta,delta)>bounds.w) return vec3(0.);
    vec4 strip=stem_path[1];
    if (abs(dot(delta,strip.xy))>strip.w+extra) return vec3(0.);
    float radius=bounds.z+extra;
    float nearest=radius*radius;
    vec4 a=stem_path[2];
    vec2 offset=vec2(0.);
    vec2 along=vec2(0.);
    float force=0.;
    for (int i=3;i<10;i++){
        vec4 b=stem_path[i];
        vec2 v=a.xz-b.xz;
        float d2=dot(v,v);
        if(d2>.000001){
            float t=clamp(dot(anchor.xz-b.xz,v)/d2,0.,1.);
            vec4 sample_pos=mix(b,a,t);
            vec2 diff=anchor.xz-sample_pos.xz;
            float excess=max(abs(anchor.y-sample_pos.y)-.142,0.);
            float d=dot(diff,diff)+excess*excess;
            if (d<nearest){
                nearest=d;
                offset=diff;
                along=v;
                force=sample_pos.w;
            }
        }
        a=b;
    }
    if(abs(force)<.0005)return vec3(0.);
    along*=inversesqrt(max(.000001,dot(along,along)));
    vec2 side=vec2(-along.y,along.x);
    float flank=clamp(dot(side,offset)/radius*3.67,-1.,1.);
    vec2 pressed_offset=along*(.82-.527*abs(flank))+side*flank*.859;
    float pressure=force*(1.-smoothstep(.094,1.,sqrt(nearest)/radius));
    return vec3(pressed_offset*pressure,max(0.,pressure));
}
