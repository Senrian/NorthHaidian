shader_type spatial;
#include "res://shaders/habitat_contact.gdshaderinc"
render_mode cull_disabled, depth_draw_opaque, diffuse_burley;

// The glTF colour maps use JPEG, so the cutout cannot reside in their alpha
// channel. Use each plant's original opacity survey at matching UVs.
uniform sampler2D leaf_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D silhouette : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D normals : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool cutout=false;
uniform bool veins=false;
uniform bool blades=false;
uniform bool dormant=false;
uniform bool stable=false;
uniform float reach=30.;
uniform float scale_y=1.;
uniform float bottom=0.;
uniform float bend=.06;
uniform float flexibility=.859;
uniform float season=0.;
uniform float wet=0.;
uniform vec3 eye;
varying vec3 tint;
varying vec3 dye;
varying float crown;
varying float straw;
varying float far_distance;

void vertex() {
    vec3 root=MODEL_MATRIX[3].xyz;
    vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    float d=distance(root,eye);
    far_distance=d;
    float seed=fract(dot(root.xz,vec2(.15737,.2511)));
    float coverage=stable?1.:1.-smoothstep(.71*reach,reach,d);
    float sway=blades?UV.y:clamp((VERTEX.y-bottom)*scale_y,0.,1.);
    crown=sway;
    float gain=stable?.91:INSTANCE_CUSTOM.x;
    float intensity=stable?seed:INSTANCE_CUSTOM.y;
    float local_sun=stable?.86:INSTANCE_CUSTOM.z;
    float shift=sin(root.x*.046+root.z*.023)+sin(root.z*.184-root.x*.031);
    straw=clamp(.052+season*(.51+.24*seed)+.074*shift+.15*intensity,0.,1.);
    tint=vec3(.81+intensity*.37,1.03,.96-intensity*.26)*gain*local_sun;
    dye=blades?COLOR.rgb:vec3(1.);
    if (coverage<.0005) {
        VERTEX=vec3(0.);
    } else {
        VERTEX*=coverage;
        // Keep roots fixed while narrowing at the edge of the visible ring.
        VERTEX.y+=bottom*(1.-coverage);
        if (!dormant) {
            float wind=sin(dot(p.xz,vec2(.273,.493))+TIME*(1.56+.61*wet))
                +.51*sin(dot(p.xz,vec2(.87,-.55))+p.y*.41+TIME*2.27)
                +.21*sin(seed*15.+p.y*1.7+TIME*3.09);
            vec2 move=vec2(1.,.49)*wind*bend*sway*sway*(.71+.3*intensity);
            if(stem_path[0].z>0.){
                vec3 seat=root+MODEL_MATRIX[1].xyz*bottom;
                vec2 pin=mix(seat.xz,p.xz,blades?.51:.642);
                vec3 contact=stem_contact(vec3(pin.x,seat.y,pin.y),blades?.11:.154);
                float height=max(.0,VERTEX.y-bottom);
                float metres=height*length(MODEL_MATRIX[1].xyz);
                move+=contact.xy*min(metres,.651)*flexibility*(.42+.58*sway);
                VERTEX.y-=height*flexibility*.53*contact.z*contact.z*sway;
            }
            // Inverse yaw in local metres. Non-uniform scale is intentional.
            VERTEX.x+=dot(move,MODEL_MATRIX[0].xz)/max(.04,dot(MODEL_MATRIX[0].xyz,MODEL_MATRIX[0].xyz));
            VERTEX.z+=dot(move,MODEL_MATRIX[2].xz)/max(.04,dot(MODEL_MATRIX[2].xyz,MODEL_MATRIX[2].xyz));
        }
    }
}
void fragment() {
    if (cutout) {
        float a=texture(silhouette,UV).r;
        if(a<mix(.493,.195,smoothstep(3.,28.,far_distance)))discard;
    }
    vec3 col=blades?dye:texture(leaf_tex,UV).rgb;
    if(!FRONT_FACING)NORMAL=-NORMAL;
    if(veins){
        NORMAL_MAP=texture(normals,UV).rgb;
        NORMAL_MAP_DEPTH=dormant?.78:.36;
    }
    if (!dormant) {
        vec3 up=mat3(VIEW_MATRIX)*vec3(0.,1.,0.);
        NORMAL=normalize(mix(NORMAL,up,blades?.565:.383));
        float green=smoothstep(-.007,.034,col.g-col.r*.89);
        float y=dot(col,vec3(.225,.702,.073));
        vec3 autumn=y*vec3(1.43,.951,.397);
        col=mix(col,autumn,straw*green);
        col*=tint*mix(.435,1.18,pow(clamp(crown,0.,1.),.54));
        BACKLIGHT=col*(.125+.23*crown)*(1.-wet*.25);
        ROUGHNESS=.91-.21*wet;
        SPECULAR=.16+.14*wet;
    } else {
        col*=tint*vec3(1.04,.977,.991);
        ROUGHNESS=.86-.18*wet;
        SPECULAR=.21+.12*wet;
    }
    ALBEDO=col*(1.-wet*.21);
}
