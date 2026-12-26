shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D bark:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D fissure:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D contour:filter_linear,repeat_disable;
uniform float rain=0.;
varying vec3 ground;
varying float salt;
varying vec3 localup;
varying float foot;

void vertex(){
 vec3 origin=MODEL_MATRIX[3].xyz;
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 salt=fract(dot(origin.xz,vec2(.137,.727)));
 float h=VERTEX.y;
 foot=1.-smoothstep(.2,.95,h);
 if(foot>.0 && origin.x< -1148. && origin.x> -1790. && origin.z> -382. && origin.z<430.){
  // Roots on the downhill side follow the same metre DEM as the slope.
  // Start the deformation outside the root collar so trunks stay upright.
  vec2 size=vec2(643.,813.);
  vec2 corner=vec2(1790.5,382.5);
  float level=textureLod(contour,(origin.xz+corner)/size,0.).r;
  float at=textureLod(contour,(p.xz+corner)/size,0.).r;
  float adjustment=min(0.,at-level-.022);
  VERTEX.y+=adjustment*foot/max(.14,length(MODEL_MATRIX[1].xyz));
  VERTEX.y-=smoothstep(.28,.64,length(VERTEX.xz))*foot*.046;
 }
 ground=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-origin;
 localup=MODEL_MATRIX[1].xyz;
}

void fragment(){
 vec2 q=UV*vec2(.637,.608)+vec2(salt,salt*.101);
 vec3 a=texture(bark,q).rgb;
 vec3 b=texture(bark,q*2.76+.134).rgb;
 vec3 n=normalize(NORMAL);
 vec3 dx=dFdx(VERTEX);
 vec3 dy=dFdy(VERTEX);
 vec2 tx=dFdx(UV);
 vec2 ty=dFdy(UV);
 vec3 tangent=normalize(dx*ty.y-dy*tx.y+vec3(.000001,0.,0.));
 vec3 bitan=normalize(dy*tx.x-dx*ty.x+vec3(0.,.000001,0.));
 vec2 bump=texture(fissure,q).rg-.5;
 float visible=1.-smoothstep(7.,43.,length(VERTEX));
 float flip=sign(tx.x*ty.y-tx.y*ty.x);
 NORMAL=normalize(n+(tangent*bump.x-bitan*bump.y)*(1.19*visible*flip));
 vec3 world_n=mat3(INV_VIEW_MATRIX)*n;
 float hue=.83+.276*salt;
 vec3 skin=(a*.85+b*.15)*mix(vec3(.797,.813,.76),vec3(1.22,1.24,1.28),salt);
 float furrow=clamp((a.g-.064)*5.+.57,.66,1.092);
 float moss=smoothstep(.69,1.28,(1.-smoothstep(.0,.837,ground.y))*.62+.3*b.g+world_n.z*.21+a.r*1.39+.146*salt);
 float damp=max(foot*.39,rain*.35);
 ALBEDO=mix(skin,skin*vec3(.66,1.069,.474),moss)*COLOR.rgb*furrow*(1.-damp*.685);
 SPECULAR=.208+.102*damp;
 AO=clamp(.81+.17*furrow-.34*foot,.38,1.);
 ROUGHNESS=.896-.33*rain;
}
