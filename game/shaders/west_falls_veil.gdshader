shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D current_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float rain=0.;
varying vec3 front;
varying float flight;

void vertex(){
    // UV.y is elapsed time from a lip, not height. A strip of aerated
    // water starts compact and lengthens while falling under gravity.
    float phase=UV.y-TIME;
    float impulse=UV2.y;
    VERTEX.x+=impulse*(.035*sin(phase*14.+UV.x*7.9)+.014*cos(phase*24.+UV.x*19.));
    VERTEX.z+=impulse*(.034*cos(phase*16.+UV.x*3.)+.018*sin(phase*29.+UV.x*11.));
    front=normalize(NORMAL);
    flight=impulse;
}
void fragment(){
    float t=TIME;
    float speed=flight;
    float phase=UV.y-t;
    float crossflow=UV.x+.018*sin(UV.x*7.8+phase*11.7)+.027*cos(phase*3.21+UV.x*6.);
    vec4 rush=texture(current_map,vec2(crossflow*.827,phase*.925));
    vec4 churn=texture(current_map,vec2(crossflow*2.467,phase*1.97)+rush.rg*.033);
    vec4 lace=texture(current_map,vec2(crossflow*5.621,phase*4.167)+churn.rg*.092);
    // Persistent channels are split by the irregular leading edge.
    float channels=texture(current_map,vec2(crossflow*1.137,.271+UV.y*.045+sin(t*.893)*.031)).b;
    float holes=.514*rush.b+.324*churn.b+.252*lace.b+.389*channels;
    float rim=abs(UV2.x)+.061*(rush.b-.5)+.171*(churn.b-.5)+.097*(lace.b-.5);
    float edge=1.-smoothstep(.56,.995,rim);
    float veil=smoothstep(.261+.122*speed,.731,holes+.159*rain+.137*(1.-speed));
    float alpha=edge*veil*COLOR.a;
    if(alpha<.033)discard;
    vec3 surface=normalize(front);
    vec3 dx=vec3(1.,0.,0.);
    vec3 dy=normalize(cross(surface,dx));
    vec2 disturbance=(rush.rg-.5)*.641+(churn.rg-.5)*.795+(lace.rg-.5)*.798;
    vec3 n=normalize(surface+dx*disturbance.x+dy*disturbance.y);
    NORMAL=normalize(mat3(VIEW_MATRIX)*n);
    if(!FRONT_FACING) NORMAL=-NORMAL;
    float density=.284*rush.a+.271*churn.a+.271*lace.a+.341*lace.b+.086*channels;
    float whitewater=smoothstep(.307,.878,density+.291*speed+.239*COLOR.g+.132*rain);
    vec3 film=mix(vec3(.034,.106,.114),vec3(.179,.327,.334),holes);
    vec3 foam=mix(vec3(.289,.404,.437),vec3(.798,.854,.873),.66*lace.b+.25*churn.b+.16*rush.a);
    ALBEDO=mix(film,foam,whitewater);
    ROUGHNESS=mix(.086,.483,whitewater);
    SPECULAR=.576-.346*whitewater;
    ALPHA=alpha*mix(.566,.953,whitewater);
}
