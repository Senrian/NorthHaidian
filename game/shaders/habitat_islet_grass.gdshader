shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform sampler2D sprays : filter_linear_mipmap, repeat_disable;
uniform float wet;
uniform float season;
varying vec3 leaves;
varying vec3 mask_uv;
varying vec3 face_up;
void vertex(){
    vec3 root=MODEL_MATRIX[3].xyz;
    vec3 dv=MODEL_MATRIX[0].xyz*VERTEX.x+MODEL_MATRIX[1].xyz*VERTEX.y+MODEL_MATRIX[2].xyz*VERTEX.z;
    float d=distance(root,CAMERA_POSITION_WORLD);
    float scale=1.-smoothstep(61.,94.,d);
    float f=fract(dot(UV2,vec2(26.351,19.82))+INSTANCE_CUSTOM.y*7.53);
    float k=floor(f*4.);
    float t=UV.x;
    vec2 tex=(vec2(mod(k,2.),floor(k*.5))+vec2(UV.y,t)*.992+.004)*.5;
    mask_uv=vec3(tex,mix(.469,.287,smoothstep(4.,52.,d))-.051*t);
    float wind=dot(root.xz,vec2(.69,.51))+TIME*(1.91+.53*wet);
    float gust=sin(wind)+.43*sin(wind*1.64+f*5.7);
    VERTEX*=scale;
    VERTEX.y*=.749+.41*f;
    vec2 deflect=vec2(.064,.029)*gust*t*t*scale;
    VERTEX.x+=dot(deflect,MODEL_MATRIX[0].xz)/max(.06,dot(MODEL_MATRIX[0].xyz,MODEL_MATRIX[0].xyz));
    VERTEX.z+=dot(deflect,MODEL_MATRIX[2].xz)/max(.06,dot(MODEL_MATRIX[2].xyz,MODEL_MATRIX[2].xyz));
    float amber=clamp(INSTANCE_CUSTOM.b+.537*season+.396*(f-.5),0.,1.);
    vec3 col=mix(vec3(.062,.128,.034),vec3(.217,.264,.061),INSTANCE_CUSTOM.y);
    col=mix(col,vec3(.345,.243,.104),smoothstep(.37,1.,amber));
    float brightness=INSTANCE_CUSTOM.r*(.71+.52*COLOR.g);
    leaves=col*brightness*(.209+.876*pow(t,.73))*(1.-wet*.173);
    face_up=normalize(vec3(dv.x*.749,1.,dv.z*.749)+normalize(MODEL_MATRIX[1].xyz)*.63);
}
void fragment(){
    vec2 tuft=texture(sprays,mask_uv.xy,-1.193).rg;
    if(tuft.r<mask_uv.z)discard;
    float v=tuft.g/max(.04,tuft.r);
    ALBEDO=leaves*(.61+.818*v)*mix(vec3(1.),vec3(1.41,1.027,.689),smoothstep(.69,.921,v));
    NORMAL=normalize(mat3(VIEW_MATRIX)*face_up);
    BACKLIGHT=ALBEDO*.27;
    ROUGHNESS=.926-.171*wet;
}

