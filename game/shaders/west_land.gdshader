shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D grid:filter_linear,repeat_disable;
uniform sampler2D grass:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rock:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D litter:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D soil:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D scuff:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D veins:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D canopy:hint_default_black,filter_linear_mipmap,repeat_disable;
uniform float season=0.;
uniform float wet=0.;
varying vec3 wp;
varying vec3 norm;
vec2 uv(vec2 p){return ((p+vec2(7952.,2620.))*.5+.5)/vec2(3073.,2049.);}
float h(vec2 p){return dot(textureLod(grid,uv(p),0.).rg,vec2(1.9921875,510.));}
void vertex(){
 vec2 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
 // Morph outer ring to the eight-metre grid, sharing boundary vertices with the next LOD.
 vec2 next=vec2(-7952.,-2620.)+round((p+vec2(7952.,2620.))*.125)*8.;
 p=mix(p,next,smoothstep(291.,393.,distance(CAMERA_POSITION_WORLD.xz,p)));
 VERTEX.xz=p-MODEL_MATRIX[3].xz;
 float level=h(p);
 vec2 e=vec2(2.,0.);
 norm=normalize(vec3(h(p-e)-h(p+e),4.,h(p-e.yx)-h(p+e.yx)));
 VERTEX.y=level+.012;
 wp=vec3(p.x,level,p.y);
 NORMAL=norm;
}
float hash(vec2 p){
 vec3 t=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
 t+=dot(t,t.yzx+33.33);
 return fract((t.x+t.y)*t.z);
}
float noise(vec2 p){
 vec2 a=floor(p),b=fract(p); b=b*b*(3.-2.*b);
 return mix(mix(hash(a),hash(a+vec2(1,0)),b.x),mix(hash(a+vec2(0,1)),hash(a+1.),b.x),b.y);
}
void fragment(){
 vec2 p=wp.xz;
 vec4 data=textureLod(grid,uv(p),0.);
 float patch=noise(p*.131);
 float grains=noise(p*1.85);
 float coarse=noise(p*.021);
 float grassland=noise(p*.57)*.21+patch*.33+coarse*.46;
 float dist=length(wp-CAMERA_POSITION_WORLD);
 float grade=data.b*25.5;
 float d=grade+(grains-.5)*.4+(patch-.5)*.96;
 float path=1.-smoothstep(2.27,3.65,d);
 float track=1.-smoothstep(.12,.58,abs(grade-1.27+(grains-.5)*.22));
 float boulder=(1.-smoothstep(.62,.891,norm.y+.13*(patch-.5)))*(1.-path);
 float tarn=length((p+vec2(5910.,2085.))/vec2(159.,87.));
 float shore=(1.-smoothstep(168.58,169.28,wp.y+.28*(patch-.5)))*(1.-smoothstep(1.02,1.23,tarn));
 vec2 soil_uv=p*.337;
 mat2 rot=mat2(vec2(.66,.75),vec2(-.75,.66));
 vec3 stone=texture(rock,p*.198).rgb;
 if(norm.y<.94){
  vec3 side=texture(rock,vec2(p.x,-wp.y)*.182).rgb;
  vec3 front=texture(rock,vec2(p.y,-wp.y)*.174).rgb;
  vec3 projection=mix(side,front,smoothstep(-.22,.22,abs(norm.x)-abs(norm.z)));
  stone=mix(projection,stone,smoothstep(.59,.94,norm.y));
 }
 // At distance the outcrop is read at three scales in a warped local bedding plane.
 if(norm.y<.941 && dist>16.){
  vec2 bed=vec2(dot(p,normalize(vec2(.782,.622))),wp.y+dot(p,vec2(.089,-.18)));
  vec2 offset=vec2(coarse,noise(p*.029+20.5))*5.2+vec2(patch,grains)*.63;
  vec3 slope=texture(rock,(bed+offset)*vec2(.048,.103)).rgb;
  vec3 crag=texture(rock,(rot*p+offset*1.4+wp.y*vec2(.36,.71))*.027).rgb;
  float grain=noise(vec2(bed.x*.193,bed.y*.66)+offset*1.32);
  float layer=noise(bed*vec2(.048,.184)+offset*.72)+.33*(patch-.5);
  vec3 seam=mix(vec3(.58,.55,.51),vec3(1.06,1.,.98),smoothstep(.25,.78,layer));
  vec3 eroded=mix(crag,slope,smoothstep(.12,.79,coarse+.21*grain))*seam*(.72+.49*grain);
  stone=mix(stone,eroded,smoothstep(25.,94.,dist)*.944);
 }
 vec3 turf=texture(grass,p*.271).rgb;
 vec3 leaves=texture(litter,rot*p*.244).rgb;
 vec3 earth=texture(soil,soil_uv).rgb;
 float under=smoothstep(.39,.87,data.a+.55*(grassland-.51));
 vec3 base=mix(turf*vec3(.77,.85,.61),leaves*vec3(.77,.78,.68),under*.81);
 base=mix(base,earth*.78,smoothstep(.58,.87,grassland)*.59);
 base*=mix(vec3(.78,.88,.85),vec3(1.26,1.14,.91),coarse)*mix(1.07,.61,data.a);
 base*=mix(vec3(1.),vec3(1.48,.93,.74),season*.78);
 base=mix(base,stone*.70,clamp(boulder+shore*.88,0.,1.));
 vec3 gravel=mix(earth*vec3(1.27,1.11,.93),stone,smoothstep(.47,.80,patch*.52+grains*.48)*.53);
 gravel*=1.+.17*track-.12*(1.-smoothstep(.2,.73,d));
 base=mix(base,gravel,path*(.85+.15*track));
 float far_view=smoothstep(32.,360.,dist);
 vec3 grass_far=mix(vec3(.097,.123,.048),vec3(.039,.073,.033),data.a);
 base=mix(base,mix(grass_far,base*.8,boulder),far_view*.53*(1.-path));
 // The baked crown mask follows actual trunks instead of a repeating noise tile.
 vec2 stand=(p+vec2(5910.,2085.))/1024.;
 float bound=max(abs(stand.x),abs(stand.y));
 if(bound<.5){
  float cover=texture(canopy,stand+vec2(.50048828125)).r;
  float fade=(1.-smoothstep(.429,.495,bound))*(1.-path)*(1.-shore);
  float pockets=smoothstep(.13,.81,cover+.24*(patch-.5));
  vec3 moss=mix(vec3(.043,.068,.026),vec3(.091,.076,.033),season);
  base=mix(base,moss*(.57+.72*grassland),pockets*fade*boulder*.51);
  base*=1.-cover*fade*mix(.28,.47,smoothstep(38.,134.,dist));
 }
 base*=.76+grassland*.51;
 base*=1.-.23*wet;
 ALBEDO=base;
 NORMAL_MAP=mix(texture(veins,p*.271).rgb,texture(scuff,soil_uv).rgb,max(path,boulder));
 NORMAL_MAP_DEPTH=mix(.68,.94,path)*(1.-far_view);
 ROUGHNESS=.96-.24*wet-.21*shore;
 SPECULAR=.2;
}