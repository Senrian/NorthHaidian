shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D flagstone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D flags_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D packed : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D packed_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D clover : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D clover_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bricks : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bricks_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wet=0.;
varying vec2 pos;
void vertex(){pos=VERTEX.xz+vec2(0.,6.5);}
float rng(vec2 a){
 vec3 v=fract(a.xyx*vec3(.1023,.1113,.5362));v+=dot(v,v.zyx+33.33);
 return fract((v.x+v.z)*v.y);
}
float n2(vec2 p){
 vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);
 return mix(mix(rng(i),rng(i+vec2(1,0)),f.x),mix(rng(i+vec2(0,1)),rng(i+vec2(1,1)),f.x),f.y);
}
float walkway(vec2 p,vec2 a,vec2 b){
 vec2 d=b-a;return length(p-a-d*clamp(dot(p-a,d)/dot(d,d),0.,1.));
}
void fragment(){
 vec2 p=pos;
 float w=n2(p*1.1)*.46+n2(p*.434)*.34+n2(p*6.08)*.20;
 float sand=n2(p*3.1+23.)*.57+n2(p*.63)*.43;
 float rim=max(abs(p.x)-18.62,abs(p.y-4.45)-10.01);
 if(p.y>14.4 && abs(p.x)<2.72) rim=abs(p.x)-1.98;
 if(rim>w*.67-.01||p.y>16.92-.31*(p.x+1.6))discard;
 float way=walkway(p,vec2(0.,1.2),vec2(0.,18.))-1.15;
 way=min(way,walkway(p,vec2(0.,6.42),vec2(12.65,6.42))-.99);
 way=min(way,walkway(p,vec2(12.62,1.81),vec2(12.62,6.41))-1.01);
 way=min(way,walkway(p,vec2(-.49,6.39),vec2(-12.78,6.39))-.79);
 float step=1.-smoothstep(-.09,.09,way+(w-.5)*.57);
 float apron=max(abs(p.x)-7.22,abs(p.y-2.)-3.11);
 apron=min(apron,max(abs(p.x-12.6)-4.088,abs(p.y-2.3)-2.85));
 float brick=1.-smoothstep(-.042,.042,apron);
 float grit=1.-smoothstep(.0,.36,way-.135+.27*(w-.35));
 vec2 soil=p*.292+vec2(.13,-.9);vec2 leaves=mat2(vec2(.8,.6),vec2(-.6,.8))*p*.317;
 float cover=smoothstep(.365,.736,w+min(.13,rim*.091+.15));
 vec3 base=mix(texture(packed,soil).rgb*.874,texture(clover,leaves).rgb*vec3(.72,.885,.69),cover);
 vec3 nr=mix(texture(packed_n,soil).xyz,texture(clover_n,leaves).xyz,cover);
 base=mix(base,texture(rock,p*.43).rgb*vec3(.465,.413,.341),grit);
 nr=mix(nr,texture(rock_n,p*.43).xyz,grit);
 base=mix(base,texture(flagstone,p*.47).rgb*vec3(1.22,1.22,1.243),step);
 nr=mix(nr,texture(flags_n,p*.47).xyz,step);
 base=mix(base,texture(bricks,p*.259).rgb*vec3(.664,.693,.71),brick);
 nr=mix(nr,texture(bricks_n,p*.259).xyz,brick);
 float damper=wet*smoothstep(.29,.717,w*.42+sand*.58);
 float contact=clamp(1.-exp(-max(0.,rim+1.)*2.5),0.,.8);
 vec3 varcol=vec3(.697,.735,.646)+vec3(.59,.54,.51)*w;
 ALBEDO=base*varcol*(1.-.388*wet-.19*damper)*(1.-.36*contact);
 ROUGHNESS=clamp(.903-.178*step-.45*wet-.352*damper+.04*w,.107,1.);
 SPECULAR=.31+.234*wet;
 NORMAL_MAP=nr;
 NORMAL_MAP_DEPTH=.734-.533*damper;
 AO=.746+.247*sand;
}
