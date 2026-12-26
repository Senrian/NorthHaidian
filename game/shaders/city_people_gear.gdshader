shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/city_people_pose.gdshaderinc"
varying float grain;
varying float bib;
varying vec3 rest;
void vertex(){
    int tag=int(round(COLOR.a*255.));
    int piece=tag/32;
    bib=piece==4?1.:0.;
    grain=float(tag-piece*32)/31.;
    vec3 attachment=vec3(.0,.0,1.);
    rest=VERTEX;
    vec2 angles;
    VERTEX=costume(VERTEX,attachment,piece==4?2:piece,angles);
    NORMAL=rotate_frame(NORMAL,angles);
}
float seam(float d,float width){
    float spread=min(.006,.55*fwidth(d));
    return 1.-smoothstep(max(.0001,width-spread),width+spread+.0002,abs(d));
}
void fragment(){
    vec3 v=fract((rest+.13)*vec3(66.21,89.131,77.13));
    v+=dot(v,v.yzx+21.838);
    float speck=fract((v.x+v.y)*v.z)-.5;
    ALBEDO=COLOR.rgb*(1.+.094*speck)*(1.-.13*wet);
    if(bib>.5){
        float x=abs(rest.x);
        float y=rest.y;
        float width=.108+.071*(1.-smoothstep(1.12,1.376,y));
        float stitch=max(seam(y-1.399,.00144),seam(x-width+.008,.00137));
        float hem=seam(y-.842,.0028);
        float pocket=max(abs(rest.x)-.121,abs(y-1.118+.008*cos(rest.x*15.))-.073);
        vec3 linen=apron*COLOR.rgb*(.932+.211*speck);
        linen*=1.+.127*(1.-smoothstep(-.003,.002,pocket))-.216*seam(pocket-.002,.0038);
        vec3 thread=vec3(.639,.527,.376);
        linen=mix(linen,thread,.57*max(max(hem,stitch),seam(pocket+.006,.0012)));
        float stud=length(vec2(x-.08,y-1.39));
        linen=mix(linen,vec3(.552,.336,.116),seam(stud-.005,.00268));
        float leaf=length(vec2((x-.022)*.53,y-1.33+.56*(x-.022)));
        linen=mix(linen,thread,.871*(1.-smoothstep(.006,.009,leaf)));
        ALBEDO=linen;
    }
    ROUGHNESS=max(.102,grain-.17*wet);
    SPECULAR=.483-.211*grain;
    METALLIC=(1.-smoothstep(.28,.473,grain))*.518;
}
