shader_type spatial;
render_mode cull_disabled;
uniform float evening=0.0;
varying vec2 plane;
void vertex(){
 plane=VERTEX.xz;
}
void fragment(){
 vec2 p=plane;
 float a=1.6*TIME;
 float d=length(vec2(mod(p.x+0.9,1.8)-.9,p.y-16.0));
 float w=cos(24.0*d-2.5*a)*exp(-d*2.1);
 float x=sin(p.x*7.5+p.y*13.4-a)*.42+sin(p.y*19.7+p.x*1.77+a)*.4+w;
 float z=sin(p.y*11.5-p.x*5.3+a)*.48+cos(p.x*15.3-a)*.4+w;
 vec3 n=normalize(NORMAL+vec3(.039*x,.055*z,.025*x));
 NORMAL=n;
 float fres=pow(1.-abs(dot(n,VIEW)),3.6);
 vec3 sky=mix(vec3(.26,.45,.56),vec3(.063,.102,.143),evening);
 ALBEDO=mix(vec3(.018,.077,.089),sky,fres*.85)+.031*x*z;
 EMISSION=(sky*.26+vec3(.37,.21,.10)*evening)*(.3+.3*w+fres*.62);
 SPECULAR=.84;
 ROUGHNESS=.125;
}
