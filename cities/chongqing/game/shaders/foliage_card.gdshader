shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// The original tree skeleton supplies the local direction and stem anchor.
// Four independent sprays share each material. RG stores the orientation of
// individual leaves, B encodes their occlusion and A is linear coverage.
uniform sampler2D branch_map:filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D leaves:source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D cutout:filter_linear_mipmap,repeat_disable;
uniform bool detailed=false;
uniform bool flowering=false;
uniform vec3 tint:source_color;
uniform float season=0.;
uniform float evergreen=0.;
uniform float wind_strength=.04;
uniform float grace=.65;
varying float shade;
varying vec3 leaf_color;
varying vec2 tile;
varying vec2 softness;
void vertex(){
 vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 vec3 tree=MODEL_MATRIX[3].xyz;
 vec3 axis=normalize(NORMAL+vec3(.00002,0.,0.));
 float sample_id=fract(dot(axis,vec3(5.156,12.371,7.227)));
 // A mesh normal remains constant over a leaf cluster during motion.
 float seed=fract(52.982*fract(dot(tree.xz,vec2(.06711056,.00583715))));
 float cluster=fract(sample_id+seed);
 float id=floor(3.999*cluster);
 tile=vec2(mod(id,2.),floor(id*.5));
 float zone=.5+.22*sin(tree.x*.051+tree.z*.018)+.26*sin(tree.z*.033-tree.x*.021);
 float change=smoothstep(.18,.61,zone*.65+seed*.43+.15*sample_id);
 vec3 yellow=mix(vec3(.25,.141,.018),vec3(.528,.284,.035),seed);
 vec3 autumn=mix(yellow,vec3(.381,.051,.015),smoothstep(.56,.92,seed*.38+zone*.61+.074*cluster));
 float warmth=clamp(season+.027+smoothstep(3400.,5520.,-tree.z)*.076,0.,1.);
 leaf_color=mix(tint,autumn,warmth*change*(1.-evergreen));
 leaf_color*=mix(vec3(.794,.84,.852),vec3(1.12,1.031,.947),seed*.69+.31*cluster);
 // Branch tips flex further than their common twig. A slow, shared gust is
 // followed by a smaller, out-of-phase flutter at the outermost leaf tips.
 float f=world.x*.51+world.z*.31;
 float gust=sin(f+TIME*1.41)+.41*sin(world.y*2.13+TIME*2.93);
 float wave=sin((tree.x+tree.z*.43)*.26+TIME*.89);
 float base=smoothstep(.01,7.5,VERTEX.y)*.048*wave;
 float flutter=sin(TIME*4.62+sample_id*17.+f);
 float tip=max(0.,UV.x)*max(0.,UV.x);
 VERTEX.xz+=vec2(1.,.412)*(base+gust*wind_strength*max(0.,UV.x));
 VERTEX+=axis*(.124*tip*(UV.y-.49)+tip*wind_strength*.57*flutter);
 float radius=length(VERTEX.xz);
 shade=clamp(.29+radius*.153+VERTEX.y*.043,.48,1.24);
 if(VERTEX.y<1.98) shade=max(shade,.59+.27*smoothstep(.0,.95,VERTEX.y));
 NORMAL=normalize(vec3(VERTEX.x,.87+VERTEX.y*.15,VERTEX.z)+axis*.32);
 softness=vec2(.84+.265*cluster,.85+.19*seed);
}
void fragment(){
 float range=length(VERTEX);
 float far_leaf=smoothstep(13.,119.,range);
 vec2 data=vec2(0.);
 float value=.8;
 if(UV.x<-.5){
  value=.046;
 }else if(detailed){
  vec2 coord=(tile+clamp(UV,.004,.996))*.5;
  vec4 g=texture(branch_map,coord);
  if(g.a<mix(.386,.183,far_leaf)*grace) discard;
  data=(g.rg-.5)*2.;
  value=g.b;
 }else{
  vec2 q=vec2(.307,.006)+UV*vec2(.69,.461);
  if(texture(cutout,q).r<mix(.415,.232,far_leaf))discard;
  value=clamp(dot(texture(leaves,q).rgb,vec3(.71,3.79,.24)),.188,.84);
 }
 // Reconstruct a tangent on arbitrary baked planes. Blending the local
 // leaf normal into the crown normal gives soft, rounded canopy lighting.
 vec3 n=normalize(NORMAL);
 vec3 v=normalize(mat3(VIEW_MATRIX)*vec3(0.,1.,0.));
 vec3 u=normalize(cross(n,v)+vec3(.0001,.0001,0.));
 vec3 b=cross(n,u);
 float bend=.51-.45*far_leaf;
 n=normalize(n+(u*data.x+b*data.y)*bend);
 NORMAL=normalize(mix(n,v,.24));
 float wood=1.-smoothstep(.074,.143,value);
 vec3 c=leaf_color*COLOR.rgb*shade*clamp(value*1.71,.345,1.51)*softness.x;
 c=mix(c,vec3(.079,.047,.025)*shade,wood);
 if(flowering)c=mix(c,vec3(1.,.743,.693)*shade,smoothstep(.906,.973,value));
 ALBEDO=c;
 ROUGHNESS=mix(.664,.893,wood);
 SPECULAR=.152;
 BACKLIGHT=c*vec3(.577,.57,.332)*(1.-wood)*softness.y;
}
