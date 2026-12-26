shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D relief : filter_linear, repeat_disable;
uniform sampler2D scene_rgb : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D ways : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D north : filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool buildings;
uniform bool show_shadows=true;
uniform sampler2D shade:filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 p;
varying vec3 n;
float height(vec2 xy) {
  vec2 a=textureLod(relief,(xy/40.+vec2(500.5,1500.5))/vec2(1001.,2001.),0.).rg;
  return dot(a,vec2(255.,65280.))*.125;
}
void vertex(){
 if(!buildings){
  vec2 q=VERTEX.xz;
  VERTEX.y=height(q);
  vec2 e=vec2(40.,0.);
  n=normalize(vec3(height(q-e)-height(q+e),80.,height(q-e.yx)-height(q+e.yx)));
 }else{
  n=NORMAL;
 }
 p=VERTEX;
}
void fragment(){
 vec2 uv=(p.xz+vec2(20000.,60000.))/vec2(40000.,80000.);
 vec3 sample_color=texture(scene_rgb,uv).rgb;
 vec3 normal=normalize(n);
 vec3 sunlight=normalize(vec3(-.46,.79,.48));
 vec3 rgb=pow(sample_color,vec3(.82))*vec3(1.11,1.09,1.14);
 if(buildings){
   vec3 base=pow(textureLod(scene_rgb,uv,1.0).rgb,vec3(.78));
   if(normal.y>.8){
    float tile=fract(53.253*fract(dot(floor(p.xz/vec2(3.,8.)),vec2(.061,.085))));
    float roof=fract(51.31*fract(floor(p.y*4.)*.0753));
    rgb=mix(base*1.29,vec3(.35,.36,.355),.32)*(.83+.36*roof);
    float close=1.-smoothstep(700.,2700.,length(p-CAMERA_POSITION_WORLD));
    rgb*=1.+close*(.19*(tile-.5)-.22*step(.935,tile));
   }else{
    vec2 grid=vec2(abs(normal.x)>.65?p.z:p.x,p.y);
    vec2 line=abs(fract(grid/vec2(3.4,3.25))-.5);
    float panes=step(line.x,.28)*step(line.y,.26);
    float farfade=smoothstep(.45,2.1,length(fwidth(grid)));
    float sun=max(.0,dot(normal,sunlight));
    rgb=mix(base*.55,vec3(.33,.345,.36),.56)*(.37+sun*.85)*mix(1.-.49*panes,.85,farfade);
   }
 }else{
   vec2 road_uv=(p.xz+vec2(8100.,6300.))/24576.;
   bool central=all(greaterThan(road_uv,vec2(0.))) && all(lessThan(road_uv,vec2(1.)));
   vec3 osm=central?texture(ways,road_uv).rgb:vec3(0.);
   if(p.z< -6300.)osm=texture(north,vec2(uv.x,uv.y*1.48148148)).rgb;
   vec2 one=vec2(.00025,.0);
   vec3 blurred=(texture(scene_rgb,uv+one).rgb+texture(scene_rgb,uv-one).rgb+texture(scene_rgb,uv+.5*one.yx).rgb+texture(scene_rgb,uv-.5*one.yx).rgb)*.25;
   rgb=max(vec3(.004),rgb+clamp(sample_color-blurred,vec3(-.05),vec3(.065))*.36);
   rgb=rgb/(.88+rgb*.44);
   rgb*=.65+.44*max(0.,dot(normal,sunlight));
   float grain=fract(52.982*fract(dot(floor(p.xz*.75),vec2(.06711056,.00583715))));
   float t=clamp(1.7-length(fwidth(p.xz))*.47,0.,1.);
   rgb*=1.+.14*(grain-.5)*t;
   vec3 lake=mix(vec3(.021,.078,.088),vec3(.11,.20,.24),smoothstep(.26,1.,1.-normalize(CAMERA_POSITION_WORLD-p).y));
   rgb=mix(rgb,lake,osm.g*.85);
   rgb=mix(rgb,vec3(.128,.127,.122)+grain*.016*t,osm.r*.82);
   rgb=mix(rgb,vec3(.068,.062,.054),osm.b*.74);
   if(show_shadows && all(greaterThan(road_uv,vec2(0.))) && all(lessThan(road_uv,vec2(1.)))){
     float occ=texture(shade,road_uv).r;
     rgb*=mix(vec3(1.),vec3(.43,.495,.57),occ);
   }
 }
 float border=max(abs(p.x),abs(p.z+20000.)-20000.);
 float distance_xz=length(p.xz-CAMERA_POSITION_WORLD.xz);
 float fog=1.-exp(-pow(.000082*distance_xz,1.6));
 fog=mix(fog,1.,smoothstep(18100.,20000.,border));
 ALBEDO=mix(rgb,vec3(.49,.608,.756),fog);
}
