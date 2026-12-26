shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
uniform sampler2D pictures:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float evening=0.;
uniform bool exhibit=false;
uniform bool daylight=false;
varying vec3 pos;
void vertex(){
 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec2 q=UV;
 float d=length(CAMERA_POSITION_WORLD-pos);
 vec3 tex=texture(pictures,q).rgb;
 if(!exhibit){
  // An optically recessed display behind the real window frames.
  vec2 v=fract(q*2.);
  float edge=1.-smoothstep(.26,.50,max(abs(v.x-.5),abs(v.y-.5)));
  tex*=.74+.26*edge;
  ALBEDO=tex*.49;
  EMISSION=tex*mix(.23,.84,evening);
 }else{
  float led=1.-.17*smoothstep(.21,.36,abs(fract(q.y*496.)-.5))*(1.-smoothstep(6.,18.,d));
  ALBEDO=tex*.28;
  EMISSION=tex*(daylight?1.12:mix(.75,1.14,evening))*led;
 }
 ROUGHNESS=.40;
 SPECULAR=.24;
}