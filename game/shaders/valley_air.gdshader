shader_type fog;

// Low valley humidity is distinct from the long-range atmospheric perspective.
// Bands travel in world space, remaining anchored during camera motion.
uniform float density = 0.0065;
uniform vec3 tint : source_color = vec3(.86,.94,1.);
uniform vec2 advection=vec2(0.);
uniform float floor_height=0.;
uniform float depth_scale=1.;
uniform float wisp=1.;

float hash_air(vec2 v){
 vec3 p=fract(v.xyx*vec3(.11369,.1031,.13787));
 p+=dot(p,p.yzx+19.19);
 return fract((p.x+p.y)*p.z);
}
float drift(vec2 q){
 vec2 c=floor(q);
 vec2 t=fract(q);
 t=t*t*(3.-2.*t);
 return mix(mix(hash_air(c),hash_air(c+vec2(1.,0.)),t.x),
            mix(hash_air(c+vec2(0.,1.)),hash_air(c+vec2(1.)),t.x),t.y);
}
void fog(){
 vec3 p=WORLD_POSITION;
 vec2 d=(UVW.xz-.5)*2.;
 float fringe=1.-smoothstep(.49,.994,dot(d,d));
 vec2 a=p.xz-advection;
 vec2 b=mat2(vec2(.953,.303),vec2(-.303,.953))*a;
 float v=drift(a*vec2(.053,.083)+vec2(.031,.12)*p.y);
 float w=drift(b*vec2(.088,.287)+vec2(.1,.44)*p.y+advection*.018);
 float billow=.58*v+.28*w+.14*drift(b*.026);
 float height=floor_height+depth_scale*(.45+billow*1.48);
 float falling=1.-smoothstep(height-depth_scale*.94,height+depth_scale*.74,p.y);
 float noise=mix(.5,smoothstep(.21,.74,billow),wisp);
 DENSITY=density*falling*fringe*noise*smoothstep(.012,.143,UVW.y);
 ALBEDO=tint;
}
