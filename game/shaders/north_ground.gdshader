shader_type spatial;
#include "res://shaders/autumn.gdshaderinc"
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D valley_path:filter_linear,repeat_disable;
uniform sampler2D passage:filter_linear,repeat_disable;
uniform sampler2D grid : filter_linear, repeat_disable;
uniform sampler2D landcover : filter_linear,repeat_disable;
uniform sampler2D phase_map : filter_linear, repeat_disable;
uniform sampler2D land : source_color,filter_linear_mipmap, repeat_disable;
uniform sampler2D soil : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D litter : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D scuff : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grass : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rock : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D road : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D bumps : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform bool has_land=false;
uniform float wet=0.;
uniform sampler2D canopy:filter_linear_mipmap,repeat_disable;
#include "res://shaders/ridge_horizon.gdshaderinc"
uniform sampler2D horizon:filter_linear,repeat_disable;
uniform float evening=0.;
uniform float season=0.;
uniform sampler2D cloud_noise:filter_linear_mipmap,repeat_enable;
varying vec3 pos;
varying vec3 norm;
vec2 grid_coord(vec2 p){return ((p+vec2(7680.,11324.))*.25+.5)/vec2(2049.,2177.);}
float h(vec2 p){return dot(textureLod(grid,grid_coord(p),0.).rg,vec2(255.,65280.))/128.;}
void vertex(){
 vec2 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
 float dist=length(p-CAMERA_POSITION_WORLD.xz);
 // Stitch the inner tessellation to its coarser neighbour before switching.
 vec2 snap=round(VERTEX.xz/16.)*16.;
 vec2 off=(snap-VERTEX.xz)*smoothstep(298.,429.,dist);
 p+=off;
 VERTEX.xz+=off;
 VERTEX.y=h(p);
 vec2 d=vec2(mix(4.,16.,smoothstep(300.,430.,dist)),0.);
 norm=normalize(vec3(h(p-d)-h(p+d),2.*d.x,h(p-d.yx)-h(p+d.yx)));
 NORMAL=norm;
 pos=vec3(p.x,VERTEX.y,p.y);
}
float hash(vec2 p){return fract(52.982*fract(dot(p,vec2(.06711056,.00583715))));}
float stroke(float x,float halfwidth,float aa){
 return (1.-smoothstep(max(0.,halfwidth-aa),halfwidth+aa,abs(x)))*min(1.,halfwidth*1.6/aa);
}
void fragment(){
 vec3 n=normalize(norm);
 vec2 p=pos.xz;
 vec2 g=grid_coord(p);
 vec2 phase=texture(phase_map,g).rg*255.;
 float sdf=dot(texture(grid,g).ba,vec2(255.,65280.))/128.-256.;
 vec4 cover_data=texture(landcover,g);
 float d=(length(phase)<3.||cover_data.a>.091)?300.:abs(sdf);
 float dist=distance(pos,CAMERA_POSITION_WORLD);
 vec2 utm=(p+vec2(457.,2620.))/.22+vec2(10908.,-4400.);
 vec2 uv=(utm+vec2(20000.,60000.))/vec2(40000.,80000.);
 vec3 sat=has_land?texture(land,uv).rgb:vec3(.075,.096,.034);
 float field=smoothstep(12.,76.,d);
 vec3 veg=clamp(pow(abs(sat),vec3(.72))*vec3(.69,.95,.72),vec3(.023,.037,.018),vec3(.245,.23,.16));
 vec3 growth=texture(grass,p*.196).rgb;
 float patch=texture(grass,p*.026).r;
 float clouds=texture(cloud_noise,p*.00168+vec2(.00017,.00022)*TIME).r;
 float breakup=texture(cloud_noise,p*.051).r;
 float coat=smoothstep(.435,.65,breakup*.66+.34*texture(cloud_noise,p*.18).r);
 float seam=texture(cloud_noise,p*.012+vec2(pos.y*.055,-pos.y*.019)).r;
 float finger=texture(cloud_noise,p*vec2(.063,.023)+vec2(.024,.121)*pos.y).r;
 float exposure=(.76*seam+.33*finger+.12*breakup-.555);
 float inclination=1.-smoothstep(.793,.989,n.y+(breakup-.54)*.152-exposure*.655);
 inclination=max(inclination,smoothstep(.61,.78,breakup)*smoothstep(52.,103.,pos.y)*smoothstep(9.,15.,d)*.85);
 vec3 earth=growth*vec3(.73,.83,.62)*(.79+patch*.67);
 earth=mix(earth,veg*(.68+growth.g*1.42),.18+.6*field);
 vec2 mulch=vec2(.707*p.x+.707*p.y,.707*p.y-.707*p.x);
 vec3 loam=texture(soil,p*.42).rgb;
 vec3 scattered=texture(litter,mulch*.513).rgb;
 float scatter=texture(cloud_noise,mulch*.43).r;
 float clod=texture(cloud_noise,mulch*.11).r;
 float layer=smoothstep(.422,.691,clod*.523+.28*scatter+.16*breakup+.134*cover_data.r+season*.109);
 float speckle=smoothstep(.43,.677,breakup*.497+.35*scatter+.23*seam);
 vec3 leafy=mix(loam,scattered*1.31,clamp(layer+scattered.r*.57,0.,1.));
 float dust=smoothstep(.19,.67,.43*layer+.56*speckle+.41*(1.-smoothstep(5.,7.9,d)));
 earth=mix(earth*vec3(.83,1.04,.773),leafy,dust*.88);
 vec2 soil_bump=texture(scuff,p*.42).rg-.5;
 earth*=.726+.39*clod+.17*scatter;
 if (inclination>.01){
  vec3 b=abs(n);b/=max(.001,b.x+b.y+b.z);
  vec3 stone=texture(rock,pos.zy*.093).rgb*b.x+texture(rock,p*.114).rgb*b.y+texture(rock,pos.xy*.093).rgb*b.z;
  // Preserve irregular bedding nearby, but remove the repetitive horizontal
  // bands when a whole hillside fits into a small patch of screen.
  float strata=smoothstep(.065,.863,fract(pos.y*.29+seam*.43+p.y*.016+p.x*.008+(breakup-.5)*.21));
  strata=mix(strata,.49+.28*(seam-.5),smoothstep(80.,285.,dist));
  stone*=vec3(.631,.59,.549)*(.71+.51*strata+.28*(finger-.4));
  earth=mix(earth,stone,inclination*.945);

 }
 float farfade=smoothstep(70.,490.,dist);
 n=normalize(n+vec3(soil_bump.x,0.,-soil_bump.y)*smoothstep(5.3,6.5,d)*mix(.86,1.49,inclination));
 vec3 col=mix(earth,veg,farfade*(.846-.415*inclination));
 col*=1.-wet*.34;
 float brush=smoothstep(11.,35.,d)*cover_data.r;
 col*=mix(1.,.689,brush);
 col*=vec3(.96,1.01,.97)*mix(vec3(1.),vec3(1.32,.86,.64),season);
 col*=.85+.33*breakup;
 float valley=smoothstep(21.,68.,cover_data.a*255.);
 col=mix(col,vec3(.091,.085,.073),smoothstep(.29,.86,cover_data.g)*valley*.57);
 col=mix(col,vec3(.036,.094,.096),smoothstep(.23,.68,cover_data.b)*valley);
 float rough=.91;
 float aa=clamp(fwidth(sdf)*.72,.003,1.3);
 if(d<8.5){
  vec2 a=p*.257;
  vec2 secondary=vec2(-.189*p.y+.121*p.x,.189*p.x+.121*p.y)+vec2(.246,.592);
  vec3 tar=texture(road,a).rgb;
  vec2 bump=texture(bumps,a).rg-.5;
  float repairs=smoothstep(.321,.666,clod*.38+seam*.22+breakup*.49);
  vec2 crossbump=texture(bumps,secondary).rg-.5;
  bump=mix(bump,vec2(.55*crossbump.x+.844*crossbump.y,.55*crossbump.y-.844*crossbump.x),repairs);
  tar=mix(tar,texture(road,secondary).rgb,repairs);
  float variation=texture(road,p*.044).r;
  float fade_patch=smoothstep(.5,.79,breakup);
  float wear=exp(-pow(abs(abs(d-1.86)-.77)/.329,2.));
  float grit=smoothstep(3.62,4.35,d);
  vec3 speckle=texture(road,vec2(.31*p.x+.14*p.y,.31*p.y-.14*p.x)).rgb;
  tar=mix(tar,speckle,.22+fade_patch*.32);
  vec3 surf=tar*vec3(.421,.441,.476)*(.79+variation*.91)*mix(1.,.77,wear);
  surf=mix(surf,tar*vec3(.91,.79,.667),grit*.54);
  float doubleline=stroke(d-.111,.058,aa);
  float edge=stroke(d-3.611,.079,aa);
  float shoulder=stroke(d-5.358,.07,aa);
  float chip=texture(cloud_noise,p*.986).r;
  float paint=clamp(1.298-2.25*tar.r,.37,1.)*(1.-smoothstep(.573,.773,.68*chip+.21*clod+.31*tar.r)*.82);
  float patch_grit=smoothstep(.553,.617,breakup*.41+clod*.41+chip*.18);
  surf*=mix(1.,.846,patch_grit);
  float gravel=smoothstep(5.39,6.09,d+(chip-.5)*.41);
  surf=mix(surf,loam*.76+tar*.096,gravel);
  surf=mix(surf,vec3(.78,.52,.094)*(.8+.7*tar.r),doubleline*paint);
  surf=mix(surf,vec3(.86,.804,.69),max(edge,shoulder*.6)*paint);
  float cover=1.-smoothstep(5.43,6.32+variation*1.38,d+tar.r*.28);
  col=mix(col,surf,cover);
  float film=wet*mix(.66,1.,coat);
  col*=1.-.41*film*cover;
  rough=mix(.94,mix(.74+.06*variation-.167*wear,.082+.07*variation,film),cover);
  bump*=1.-coat*wet*.93;
  n=normalize(n+vec3(bump.x,0.,-bump.y)*.73*cover);
 }
 vec2 local_ridge=p+vec2(6848.,8076.);
 if(all(greaterThan(local_ridge,vec2(0.))) && all(lessThan(local_ridge,vec2(896.,1328.)))){
  float side=textureLod(passage,(local_ridge+.5)/vec2(896.,1328.),0.).r*12.75;
  float worn=(1.-smoothstep(.86,1.83,side+.56*(clod-.5)))*smoothstep(6.2,9.,d);
  col=mix(col,loam*vec3(1.45,1.27,1.13)*(.93+.47*breakup),worn);
 }
 col*=.723+.31*smoothstep(.29,.57,clouds);
 vec3 shade=texture(horizon,((p+vec2(7680.,11324.))*.125+.5)/vec2(1025.,1089.)).rgb;
 // Precomputed contacts for woods outside the live shadow cascades.
 vec2 trees=((p+vec2(7680.,11324.))*.5+.5)/vec2(4097.,4353.);
 vec2 shift=mix(vec2(2.24,2.14),vec2(-6.9,2.1),evening)/vec2(4097.,4353.);
 float contact=texture(canopy,trees).r;
 float shade_tree=texture(canopy,trees+shift).r;
 shade_tree=mix(shade_tree,.65*shade_tree+.35*texture(canopy,trees+shift*1.59).r,evening);
 col*=mix(vec3(1.),vec3(.28,.34,.41),clamp(.56*contact+.84*shade_tree,0.,1.)*smoothstep(5.6,16.,d));
 vec2 local_ne=p+vec2(4320.,10848.);
 if(all(greaterThan(local_ne,vec2(0.))) && all(lessThan(local_ne,vec2(3712.,2384.)))){
  vec2 trail=textureLod(valley_path,(local_ne+.5)/vec2(3712.,2384.),0.).rg;
  float edge=trail.r*12.75+(clod-.5)*.43+(breakup-.5)*.29;
  float foot=step(-2000.,p.x)*smoothstep(-10196.,-10143.,p.y);
  float width=mix(1.53,2.75,foot);
  float lane=1.-smoothstep(width-.52,width+.37,edge);
  float rut=1.-smoothstep(.0,.51,abs(trail.r*12.75-1.03));
  vec3 grit=texture(rock,p*.466).rgb;
  vec3 dirt=mix(loam*vec3(1.46,1.27,1.11),grit*.89,.23+.34*clod);
  dirt*=mix(.79,1.13,scatter)*(.98-.15*rut*foot)*(1.-wet*.32);
  vec3 yard=mix(loam,texture(grass,p*.276).rgb*vec3(.58,.76,.49),smoothstep(.18,.76,clod+.28*breakup));
  if(p.x< -2000.) yard=mix(texture(grass,p*.196).rgb*vec3(.73,.93,.52),yard,.19+.35*clod);
  float court=(1.-smoothstep(54.,63.,abs(p.y+9680.)))*(1.-smoothstep(62.,72.,abs(p.x+1024.)));
  yard=mix(yard,loam*vec3(1.15,1.06,.94),court*.72);
  col=mix(col,yard*(.72+.49*breakup)*(1.-.31*wet),trail.g*.81);
  col=mix(col,dirt,lane);
  rough=mix(rough,.95-wet*.42,lane);
 }
 col*=1.-.41*shade.b;
 ALBEDO=col*mix(vec3(1.),vec3(.46,.58,.74),(use_path?mountain_shadow(p):mix(shade.r,shade.g,evening))*smoothstep(104.,252.,dist));
 NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
 if(season>.5 && d<8.5) ALBEDO=scatter_litter(ALBEDO,p,(.045+.59*smoothstep(3.84,5.82,d))*(.33+.85*clod),dist);
 ROUGHNESS=rough;
 SPECULAR=.19+wet*.35*(1.-rough);
}
