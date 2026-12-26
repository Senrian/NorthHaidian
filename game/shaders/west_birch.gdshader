shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D grain:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 pos;
varying float salt;
void vertex(){
 pos=VERTEX;
 salt=fract(dot(MODEL_MATRIX[3].xz,vec2(.531,.241)));
}
void fragment(){
 vec2 p=vec2(pos.x*.71+pos.z*.51,pos.y);
 vec3 bark=texture(grain,vec2(p.y*.27,p.x)+salt).rgb;
 float crack=texture(grain,vec2(p.y*1.5,p.x*.47)+salt).r;
 float scale=texture(grain,vec2(p.y*.59,p.x*.76)-salt).g;
 float eye=smoothstep(.16,.31,crack*.63+scale*.62);
 float whiten=clamp(.44+.39*smoothstep(.05,1.48,p.y)-.49*eye-1.2*max(0.,.105-bark.r),.12,.92);
 whiten*=smoothstep(.016,.084,bark.r+.038);
 ALBEDO=mix(bark*.51,vec3(.683,.651,.592),whiten)*mix(.6,1.,smoothstep(0.,1.1,p.y));
 ROUGHNESS=.91;
 SPECULAR=.14;
}