shader_type spatial;
render_mode cull_disabled,depth_draw_opaque;
uniform sampler2D ridge_grid:filter_linear,repeat_disable;
uniform sampler2D valley:filter_linear,repeat_disable;
uniform sampler2D passage:filter_linear,repeat_disable;
uniform sampler2D pages:source_color,filter_linear_mipmap,repeat_disable;
varying vec2 cell;
varying float tint;
varying float range_fade;
#include "res://shaders/ridge_horizon.gdshaderinc"
uniform sampler2D horizon:filter_linear,repeat_disable;
uniform float evening=0.;
uniform float season=0.;
varying vec4 warm;
void vertex(){
 vec3 origin=MODEL_MATRIX[3].xyz;
 vec2 zone_ridge=origin.xz+vec2(6848.,8076.);
 if(all(greaterThan(zone_ridge,vec2(0.))) && all(lessThan(zone_ridge,vec2(896.,1328.)))){
  float road_dist=textureLod(passage,(zone_ridge+.5)/vec2(896.,1328.),0.).r*12.75;
  if(road_dist<12.)origin.y=dot(textureLod(ridge_grid,((origin.xz+vec2(7680.,11324.))*.25+.5)/vec2(2049.,2177.),0.).rg,vec2(1.9921875,510.))-.27;
  if(road_dist<4.6 || distance(origin.xz,vec2(-6324.,-6836.))<32. || distance(origin.xz,vec2(-6270.,-7378.))<11.) origin.y-=128.;
 }
 vec2 valley_pos=origin.xz+vec2(4320.,10848.);
 if(all(greaterThanEqual(valley_pos,vec2(0.))) && all(lessThan(valley_pos,vec2(3712.,2384.)))){
  float cleared=textureLod(valley,(valley_pos+.5)/vec2(3712.,2384.),0.).g;
  origin.y=dot(textureLod(ridge_grid,((origin.xz+vec2(7680.,11324.))*.25+.5)/vec2(2049.,2177.),0.).rg,vec2(1.9921875,510.))-.28;
  if(cleared>.46)origin.y-=335.;
 }
 vec3 dif=CAMERA_POSITION_WORLD-origin;
 float dist=length(dif);
 float kind=mod(INSTANCE_CUSTOM.x,8.);
 cell=vec2(mod(kind,4.),floor(kind*.25));
 vec3 shade=textureLod(horizon,((origin.xz+vec2(7680.,11324.))*.125+.5)/vec2(1025.,1089.),0.).rgb;
 tint=INSTANCE_CUSTOM.w*(1.-shade.b*.38)*(1.-.4*(use_path?mountain_shadow(origin.xz):mix(shade.r,shade.g,evening))*smoothstep(94.,205.,dist));
 float seed=fract(52.982*fract(dot(origin.xz,vec2(.06711056,.00583715))));
 float zone=.5+.22*sin(origin.x*.051+origin.z*.018)+.26*sin(origin.z*.033-origin.x*.021);
 float group=.5+.25*sin(origin.z*.031+origin.x*.025)+.13*cos(origin.x*.097-origin.z*.008)+.12*sin(origin.z*.097);
 tint*=mix(.63,.94,group);
 vec3 gold=mix(vec3(1.014,.658,.162),vec3(1.54,1.008,.214),.64*group+.36*seed);
 vec3 autumn=mix(gold,vec3(1.406,.266,.102),smoothstep(.52,.91,seed*.21+zone*.58+group*.31));
 float change=smoothstep(.18,.69,zone*.67+seed*.388+group*.085);
 warm=vec4(autumn,clamp(season+.081,0.,1.)*change*((kind==1. || kind==5.)?0.:1.));
 float near_fade=INSTANCE_CUSTOM.x>=8.?smoothstep(107.,133.,dist):1.;
 range_fade=(1.-smoothstep(1240.,1840.,dist))*near_fade;
 vec3 to_cam=normalize(dif);
 vec3 side=normalize(cross(vec3(0.,1.,0.),to_cam)+vec3(.00001,0.,0.));
 vec3 axis=normalize(mix(vec3(0.,1.,0.),cross(to_cam,side),smoothstep(.22,.99,abs(to_cam.y))*.91));
 vec3 shift=side*((UV.x-.5)*15.*INSTANCE_CUSTOM.y)+axis*((14.02-15.*UV.y)*INSTANCE_CUSTOM.z);
 shift.y-=.5;
 VERTEX=shift+origin-MODEL_MATRIX[3].xyz;
 NORMAL=normalize(vec3(0.,.9,0.)+side*(UV.x-.5)*1.7+to_cam*.365);
}
void fragment(){
 vec2 coord=(cell+clamp(UV,vec2(.008),vec2(.992)))*vec2(.25,.5);
 vec4 img=texture(pages,coord);
 float mask=mix(.43,.128,smoothstep(32.,762.,-VERTEX.z));
 if(img.a*range_fade<mask) discard;
 vec3 foliage=mix(img.rgb,warm.rgb*dot(img.rgb,vec3(.33,1.025,.194)),warm.w);
 // Shelter at the lower crown, softer highlights at the leaf tips.
 float shelter=mix(.57,1.04,smoothstep(.17,.84,1.-UV.y));
 ALBEDO=foliage*tint*vec3(.529,.556,.484)*shelter;
 BACKLIGHT=ALBEDO*.25;
 ROUGHNESS=.95;
 SPECULAR=.1;
}
