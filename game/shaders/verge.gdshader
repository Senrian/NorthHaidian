shader_type spatial;
#include "res://shaders/habitat_contact.gdshaderinc"
render_mode cull_disabled,world_vertex_coords,depth_draw_opaque;
uniform sampler2D sprays : filter_linear_mipmap,repeat_disable;
uniform sampler2D grid:filter_linear,repeat_disable;
uniform sampler2D built:filter_linear,repeat_disable;
uniform sampler2D wetland:filter_linear,repeat_disable;
uniform sampler2D wind:filter_linear_mipmap,repeat_enable;
uniform sampler2D soil_shadow:filter_linear_mipmap,repeat_disable;
uniform float span=44.;
uniform float lod=0.;
uniform float season=0.;
uniform float damp=0.;
varying vec3 dye;
varying float rim;
varying vec3 field_uv;

vec2 rnd(vec2 p){
 vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
 q+=dot(q,q.yzx+33.33);
 return fract((q.xx+q.yz)*q.zy);
}
void vertex(){
 vec3 local=VERTEX-MODEL_MATRIX[3].xyz;
 vec2 scale=vec2(2049.,2177.);
 vec2 relative=MODEL_MATRIX[3].xz-CAMERA_POSITION_WORLD.xz;
 vec2 a=CAMERA_POSITION_WORLD.xz+mod(relative+.5*span,span)-span*.5;
 vec2 seed=rnd(floor((a+vec2(9863.,12488.))*5.));
 a+=(seed-.5)*(.16+.31*lod);
 float d=distance(a,CAMERA_POSITION_WORLD.xz);
 vec2 cell=(a+vec2(7680.,11324.))*.25;
 vec2 uv=(cell+.5)/scale;
 vec2 vv=(cell*2.+.5)/vec2(4097.,4353.);
 vec4 gd=textureLod(grid,uv,0.);
 float verge=abs(dot(gd.ba,vec2(255.,65280.))/128.-256.);
 vec4 use=textureLod(wetland,uv,0.);
 float solid=textureLod(built,vv,0.).r;
 if (use.a>.108) verge=50.;
 float keep=smoothstep(5.89,7.11,verge)*(1.-smoothstep(.011,.19,solid));
 keep*=1.-smoothstep(.1,.45,max(use.b,use.g));
 keep*=(1.-smoothstep(.378,.49,d/span));
 vec2 patch=vec2(textureLod(wind,a*.031,1.3).r, textureLod(wind,a*.119,1.1).r);
 float variation=clamp((patch.x*.66+patch.y*.34-.26)*2.15,0.,1.);
 keep*=smoothstep(.065,.39,variation+.19*seed.x+.22*use.r);
 float y=dot(gd.rg,vec2(255.,65280.))/128.;
 keep*=1.-smoothstep(35.,94.,abs(CAMERA_POSITION_WORLD.y-y));
 if(lod>.5)keep*=smoothstep(7.,19.,d);
 if(lod>1.5)keep*=smoothstep(36.,58.,d);
 if (a.y> -2622. || a.y< -11322. || a.x< -7678. || a.x>510.) keep=0.;
 if(keep<.022){
  VERTEX=vec3(a.x,y-2.,a.y);
  NORMAL=vec3(0.,1.,0.);
  dye=vec3(0.);
  rim=0.;
  field_uv=vec3(0.);
 }else{
  // Match either face of the four metre terrain cell rather than a smoothed height.
  ivec2 idx=ivec2(floor(cell));
  vec2 f=fract(cell);
  vec2 weights=vec2(255.,65280.)/128.;
  float h0=dot(texelFetch(grid,idx,0).rg,weights);
  float hx=dot(texelFetch(grid,idx+ivec2(1,0),0).rg,weights);
  float hz=dot(texelFetch(grid,idx+ivec2(0,1),0).rg,weights);
  float h3=dot(texelFetch(grid,idx+ivec2(1,1),0).rg,weights);
  float corner=h3-hx-hz+h0;
  // Near terrain uses a PlaneMesh. Its shared edge runs between the
  // (1,0) and (0,1) corners, so only the far triangle includes h3.
  float diagonal=f.x+f.y-1.;
  y=h0+(hx-h0)*f.x+(hz-h0)*f.y+corner*max(0.,diagonal);
  vec2 gradient=vec2(hx-h0,hz-h0)+vec2(diagonal>0.?corner:0.);
  float slope=length(gradient);
  vec3 up=normalize(vec3(-gradient.x,4.,-gradient.y));
  keep*=1.-smoothstep(2.13,3.54,slope);
  float t=seed.x*6.2831853;
  mat2 turn=mat2(vec2(cos(t),sin(t)),vec2(-sin(t),cos(t)));
  float spread=1.38+lod*.274;
  vec2 lateral=turn*local.xz*spread;
  float q=UV.x;
  float fan=fract(dot(UV2,vec2(26.351,19.82))+seed.x*7.53);
  float variant=floor(fan*4.);
  vec2 shape_uv=(vec2(mod(variant,2.),floor(variant*.5))+vec2(UV.y,UV.x)*.992+.004)*.5;
  field_uv=vec3(shape_uv,COLOR.a<.5?mix(.468,.267,smoothstep(1.,42.,d))-.054*q:-1.);
  float gust=sin(dot(a,vec2(.279,.465))+TIME*1.83)+.48*sin(dot(a,vec2(.879,-.639))+TIME*2.72);
  float size=keep*(.459+.489*variation+.388*seed.y);
  vec2 p=a+lateral*size;
  p+=vec2(.089,.042)*gust*q*q*size;
  vec2 foot=turn*UV2*spread;
  float base=y-.018-min(.078,abs(corner)*.031)+dot(mix(lateral,foot,q)*size,gradient*.25);
  float rise=size*local.y*(1.284+.238*fan);
  if(lod<1.5 && stem_path[0].z>0.){
   vec2 spot=a+foot*size;
   vec3 impulse=stem_contact(vec3(spot.x,y+dot(foot*size,gradient*.25),spot.y),.082);
   p+=impulse.xy*max(.0,rise)*(.423+.521*q);
   rise*=1.-.686*impulse.z*impulse.z*q;
  }
  VERTEX=vec3(p.x,base+rise,p.y);
  vec2 n=turn*(UV2*1.324+local.xz*.529);
  NORMAL=normalize(up*.91+vec3(n.x,.16,n.y)*(.52+q*.18));
  float yellow=clamp(.62-variation*.65+season*.575+seed.y*.156+(1.-COLOR.r)*.31,0.,1.);
  vec3 blade=mix(vec3(.041,.088,.018),vec3(.168,.186,.045),clamp(.22+q*.59+seed.x*.19,0.,1.));
  vec3 straw=mix(vec3(.086,.067,.031),vec3(.331,.236,.09),q);
  vec3 color=mix(blade,straw,smoothstep(.35,.95,yellow));
  color*=mix(vec3(.793,.876,.812),vec3(1.146,1.038,.951),fan);
  float shadow=textureLod(soil_shadow,vv,0.).r;
  dye=color*(.64+.53*COLOR.r)*(.39+.62*smoothstep(.0,.74,q))*(1.-.5*shadow)*(1.-.19*damp);
  rim=q;
 }
}
void fragment(){
 if(!FRONT_FACING) NORMAL=-NORMAL;
 NORMAL=normalize(mix(NORMAL,mat3(VIEW_MATRIX)*vec3(0.,1.,0.),.64));
 vec3 shade=dye;
 if(field_uv.z>0.){
  vec2 tuft=texture(sprays,field_uv.xy,-1.169).rg;
  if(tuft.r<field_uv.z)discard;
  float tone=tuft.g/max(.07,tuft.r);
  shade*=.641+.777*tone;
  shade*=mix(vec3(1.),vec3(1.41,1.067,.673),smoothstep(.694,.933,tone));
 }else{
  shade*=.94+.235*(1.-smoothstep(.01,.178,abs(UV.y-.5)));
 }
 ALBEDO=shade;
 BACKLIGHT=shade*.36*rim;
 ROUGHNESS=.93-.15*damp;
 SPECULAR=.13;
}
