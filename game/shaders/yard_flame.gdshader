shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
varying float seed;
float h(vec2 p){vec3 n=fract(p.xyx*vec3(.113,.137,.095));n+=dot(n.yzx,n+27.5);return fract((n.x+n.z)*n.y);}
float n(vec2 p){vec2 q=fract(p);q=q*q*(3.-2.*q);p=floor(p);return mix(mix(h(p),h(p+vec2(1,0)),q.x),mix(h(p+vec2(0,1)),h(p+vec2(1,1)),q.x),q.y);}
void vertex(){seed=dot(MODEL_MATRIX[3].xyz,vec3(1.,2.,.07))+MODEL_MATRIX[0].x*15.;}
void fragment(){
 float y=1.-UV.y;
 float t=TIME*1.93+seed;
 float x=UV.x*2.-1.+y*.284*sin(t*3.54+y*6.);
 vec2 st=vec2(x*2.+seed,y*2.5-t);
 float grain=.59*n(st)+.27*n(st*2.3+sin(t))+.14*n(st*6.-vec2(0,t*1.2));
 float body=(.91-grain*.34)-abs(x)*.77-y*.876+(grain-.52)*1.13;
 float a=smoothstep(.0,.21,body)*smoothstep(.0,.115,y)*(1.-smoothstep(.78,.97,y))*(1.-smoothstep(.69,.98,abs(x)));
 ALBEDO=mix(vec3(2.31,.247,.012),vec3(3.7,2.,.35),smoothstep(.05,.7,body));
 ALPHA=a*.77;
}
