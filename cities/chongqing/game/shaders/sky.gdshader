shader_type sky;
// HDR photos drive both the panorama and the image-based ambient lighting.
uniform sampler2D noon : filter_linear_mipmap, repeat_enable;
uniform sampler2D dusk : filter_linear_mipmap, repeat_enable;
uniform vec3 sky_horizon : source_color;
uniform vec3 sky_ground : source_color;
uniform vec3 sky_top : source_color;
uniform vec3 sun_dir;
uniform int phase=0;
uniform float cloudiness=0.;
uniform float rain=0.;
uniform bool animated=false;
uniform vec3 orbit_sun=vec3(.2,.7,.6);
uniform vec3 moon_dir=vec3(-.63,.428,-.647);
uniform vec3 sky_mix=vec3(1.,0.,0.);
uniform float aureole=.55;
uniform float wind_offset=0.;

float hash(vec2 p){
 vec3 x=fract(p.xyx*vec3(.1031,.1030,.0973));
 x+=dot(x,x.yzx+33.33);
 return fract((x.x+x.y)*x.z);
}
float noise_cloud(vec2 p){
 vec2 f=fract(p); f=f*f*(3.-2.*f);
 vec2 q=floor(p);
 return mix(mix(hash(q),hash(q+vec2(1,0)),f.x),mix(hash(q+vec2(0,1)),hash(q+vec2(1,1)),f.x),f.y);
}
float veil(vec2 p){
 float v=0.;
 mat2 rot=mat2(vec2(1.69,1.25),vec2(-1.25,1.69));
 v+=.57*noise_cloud(p); p=rot*p;
 v+=.24*noise_cloud(p); p=rot*p;
 v+=.125*noise_cloud(p); p=rot*p;
 v+=.065*noise_cloud(p);
 return v;
}
vec3 night_sky(vec3 d,vec3 moon,float h){
 float s=max(0.,dot(moon,d));
 vec3 c=mix(vec3(.016,.024,.05),vec3(.0012,.0025,.011),pow(h,.415));
 // Light pollution rises above the horizon, strongest toward the city.
 c+=vec3(.046,.025,.012)*pow(max(.0,1.-h),11.)*(.34+.66*max(0.,d.z));
 c+=vec3(.038,.065,.114)*pow(s,65.)+vec3(.12,.197,.261)*pow(s,1840.);
 vec2 q=d.xz/(.34+h)*119.;
 float point=hash(floor(q));
 float lum=smoothstep(.978,1.,point)*(1.-smoothstep(.014,.115,length(fract(q)-.5)));
 c+=vec3(.42,.51,.74)*lum*smoothstep(.1,.52,h);
 vec3 ex=normalize(cross(vec3(0.,1.,0.),moon)+vec3(.0001,0.,0.));
 vec2 uv=vec2(dot(d,ex),dot(d,cross(moon,ex)))*106.;
 float disc=(1.-smoothstep(.855,1.,length(uv)))*step(.996,s);
 float face=.62+.32*noise_cloud(uv*4.7);
 float shade=smoothstep(.77,.944,length(uv+vec2(-.74,.13)));
 return c+vec3(.98,1.09,1.16)*disc*face*(.12+1.98*shade);
}
void sky(){
 vec3 d=normalize(EYEDIR);
 float h=max(d.y,0.);
 vec3 v=animated ? normalize(orbit_sun) : normalize(sun_dir);
 vec3 weights=animated ? sky_mix : (phase==0?vec3(1.,0.,0.):(phase==1?vec3(0.,1.,0.):vec3(0.,0.,1.)));
 float s=max(0.,dot(v,d));
 vec2 uv=vec2((atan(d.x,d.z)-atan(v.x,v.z))/TAU,acos(h)/PI);
 vec3 c=vec3(.0);
 if(weights.x>.001){
  vec3 c_day=textureLod(noon,uv+vec2(.59473,0.),0.).rgb;
  c+=weights.x*min(c_day,vec3(6.))*vec3(1.03,1.17,1.32);
 }
 if(weights.y>.001){
  vec3 turn=textureLod(dusk,uv+vec2(.6084,0.),0.).rgb*vec3(.72,.56,.50);
  turn+=vec3(1.,.54,.16)*(pow(s,48.)*.9+pow(s,640.)*1.5);
  float dawn=animated?smoothstep(.32,.86,v.x):0.;
  // A cooler, clearing sky at first light leaves the eastern band apricot.
  float height_mix=smoothstep(-.013,.47,h);
  vec3 cool=vec3(.68,.841,1.065)*dot(turn,vec3(.27,.60,.13));
  cool=mix(cool,cool*vec3(.56,.93,1.32),height_mix);
  turn=mix(turn,cool,dawn*min(.837,.31+.492*height_mix+.26*(1.-s)));
  float blue=animated ? 1.-smoothstep(-.089,.109,v.y) : 0.;
  turn=mix(turn,turn*vec3(.26,.49,.98)+vec3(.012,.017,.048),blue*mix(.4,1.,smoothstep(.0,.26,h)));
  c+=turn*weights.y;
 }
 if(weights.z>.001)c+=night_sky(d,normalize(moon_dir),h)*weights.z;
 vec2 layer=d.xz/(.22+h);
 if(cloudiness>.01){
  float light=dot(c,vec3(.23,.68,.09));
  float billow=veil(layer*3.35+vec2(wind_offset,wind_offset*.48));
  vec3 cloud=vec3(.811,.903,1.043)*(.054+light*.673);
  if(rain>.001){
   cloud=vec3(.525,.631,.735)*(.118+.447*billow+.28*min(1.,light))*mix(1.,.06,weights.z);
   cloud*=mix(vec3(1.),vec3(1.34,1.04,.952),weights.y*(.55+.45*pow(s,3.)));
   cloud+=vec3(.063,.088,.117)*smoothstep(.55,.81,billow)*(1.-weights.z);
  }
  c=mix(c,cloud,cloudiness*(1.-weights.z*(1.-rain)*.78));
 }else if(animated && weights.z<.96){
  float cirrus=veil(layer*vec2(2.9,8.7)+vec2(wind_offset,wind_offset*.36));
  c=mix(c,vec3(1.31,1.25,1.17)*weights.x+vec3(.62,.39,.33)*weights.y,.145*smoothstep(.491,.8,cirrus)*smoothstep(.05,.35,h));
 }
 if(!AT_CUBEMAP_PASS){
  float disk=smoothstep(.999947,.999978,s)*smoothstep(-.013,.028,v.y)*(1.-cloudiness)*(1.-weights.z);
  float haze=pow(s,36.)*.114+pow(s,426.)*.294+pow(s,2480.)*.78;
  c+=haze*aureole*mix(vec3(1.12,1.,.91),vec3(1.58,.721,.28),weights.y);
  c+=(vec3(8.)*weights.x+vec3(8.,4.,1.6)*weights.y)*disk;
 }
 c=mix(sky_horizon*1.22,c,.42+.58*smoothstep(0.,.13,h));
 COLOR=mix(sky_ground*.48,c,smoothstep(-.18,.0,d.y));
}
