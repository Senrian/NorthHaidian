shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Each folded leaf has its own stem, midrib, primary and secondary veins.
// UV is measured from the centre line and the root. UV2 is age and seed.
uniform float growth=1.;
uniform float wet=0.;
uniform float rain=0.;
uniform float cooked=0.;
uniform bool harvest=false;
varying vec3 dye;
varying float outer;
varying float seed;
varying float near_leaf;
varying float stalk;
float hash2(vec2 p) {
    vec3 a=fract(p.xyx*vec3(.1031,.1378,.1187));
    a+=dot(a,a.yxz+17.72);
    return fract((a.y+a.z)*a.x);
}
float fine(vec2 p) {
    vec2 i=floor(p),f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(hash2(i),hash2(i+vec2(1.,0.)),f.x),mix(hash2(i+vec2(0.,1.)),hash2(i+1.),f.x),f.y);
}
void vertex() {
    vec3 root=MODEL_MATRIX[3].xyz;
    outer=UV2.x;
    seed=fract(UV2.y+.27*fract(dot(root.xz,vec2(.091,.129))));
    if(harvest)seed=UV2.y;
    dye=pow(COLOR.rgb,vec3(2.15));
    stalk=1.-COLOR.a;
    near_leaf=1.-smoothstep(3.3,10.,distance(root,CAMERA_POSITION_WORLD));
    float t=UV.y;
    if(!harvest) {
        float f=clamp(growth+(growth-1.)*outer*.203,.04,1.);
        VERTEX*=vec3(f,f*(1.21-.21*f),f);
        float w=sin(dot(root.xz,vec2(.274,.49))+TIME*(1.56+rain*.61));
        w+=.42*sin(TIME*2.62+seed*6.283)+.27*cos(TIME*3.7+root.x);
        VERTEX.xz+=vec2(.0065,.0034)*w*t*t*f;
        VERTEX.y+=.0038*sin(seed*32.+TIME*2.1)*t*t*f;
    } else {
        VERTEX.xz*=1.-.172*cooked;
        VERTEX.y*=1.-.061*cooked;
        VERTEX.x+=.012*cooked*sin(7.*t+26.*seed)*t;
    }
}
void fragment() {
    if(dot(VIEW,NORMAL)<0.)NORMAL=-NORMAL;
    vec2 uv=UV;
    float x=abs(uv.x),t=uv.y;
    float sharp=near_leaf;
    float rib=1.-smoothstep(.011,.096,x);
    float width=1.-smoothstep(.026,.655,t);
    float white=max(stalk,max(width,(1.-smoothstep(.021,.148+.309*width,x))*(1.-smoothstep(.431,.968,t))));
    float wax=0.;
    float veins=0.;
    vec3 col=dye;
    float damp=max(wet,rain);
    if(sharp>.003) {
        float grain=fine(uv*vec2(14.,24.)+seed*21.);
        float mottled=fine(uv*vec2(3.1,7.8)-seed*42.);
        // Occasional flea-beetle holes and bitten rims, mostly on older leaves.
        if(stalk<.5 && outer>.278 && t>.414 && x>.232 && !harvest) {
            vec2 cell=uv*vec2(5.,9.)+vec2(seed*7.,seed*16.);
            float k=hash2(floor(cell)+seed);
            float radius=.051+.101*outer+.058*grain;
            if((k>.967 && length(fract(cell)-.5)<radius*sharp) ||
               (x>.759 && k>.894 && x>1.-(.148+.054*grain)*sharp*sin(3.14159*fract(cell.y))))discard;
        }
        float a=(t-.167*x-.067*x*x)*32.+seed*6.283;
        float b=abs(sin(a));
        float lateral=(1.-smoothstep(.0,.256,b))*smoothstep(.219,.548,t);
        float secondary=sin(4.*a-13.*x+.621*sin(a));
        veins=((.468*lateral+.083*secondary)*(1.-x*.743)+.263*rib)*sharp;
        float wrinkled=sin(a*2.+.49*sin(19.*x))*(1.-white);
        vec3 tangent=normalize(cross(NORMAL,vec3(.181,.947,.264)));
        NORMAL=normalize(NORMAL+tangent*(wrinkled*.059+.12*(grain-.5))*sharp);
        float scar=smoothstep(.868,1.,x)*smoothstep(.58,.87,grain)*outer;
        col*=1.+sharp*(.292*(mottled-.51)+.133*(grain-.46));
        col=mix(col,vec3(.221,.134,.054),scar*.74*sharp);
        if(damp>.027 || cooked>.011) {
            vec2 tile=uv*vec2(10.4,19.6)+seed*7.;
            vec2 id=floor(tile);
            float key=hash2(id+seed);
            vec2 delta=fract(tile)-vec2(.26+.47*hash2(id*1.38),.277+.439*hash2(id+.768));
            float spot=(1.-smoothstep(.038,.177,length(delta)))*step(.902-.244*damp,key);
            wax=spot*sharp*damp;
            NORMAL=normalize(NORMAL+wax*vec3(delta*5.,.0));
        }
    }
    vec3 petiole=mix(vec3(.781,.811,.538),vec3(.391,.532,.18),smoothstep(.095,.67,t));
    col=mix(col,petiole,white);
    col=mix(col,vec3(.227,.372,.083),(.288*abs(veins)+.076*sharp)*(1.-white));
    col*=1.+veins;
    col+=wax*vec3(.119,.147,.121);
    col=mix(col,col*vec3(.534,.748,.389),cooked*(1.-white*.43));
    col*=.643+.396*smoothstep(.0,.528,t);
    if(!harvest)col*=.77+.26*outer;
    ALBEDO=col*(1.-.113*damp);
    BACKLIGHT=col*(.201+.059*t)*(1.-white*.49);
    SPECULAR=.223+.171*damp+.071*cooked+.172*wax;
    ROUGHNESS=clamp(.666-.197*damp-.225*cooked-.247*wax,.113,.813);
}
