// Ground-space leaf litter. Each patch shares a wind direction and a mix of
// brown and gold. Bases lie in the receiving surface, blades have rolled edges.
vec3 scatter_litter(vec3 albedo,vec2 p,float amount,float dist){
 if(amount<.036 || dist>30.) return albedo;
 vec2 cell=p*2.76;
 vec2 loc=floor(cell);
 vec3 h=fract(vec3(loc.xyx)*vec3(.10537,.11469,.13991));
 h+=dot(h,h.yzx+27.691);
 vec3 r=fract((h.xxy+h.yzz)*h.zyx);
 if(r.x>amount) return albedo;
 vec2 xy=fract(cell)-(.5+(r.yz-.5)*.61);
 float a=6.283*fract((r.x+r.z)*27.9);
 vec2 u=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*xy;
 u/=mix(.077,.148,fract(14.54*r.y));
 float j=fract(r.z*94.01);
 float x=u.x+.056*sin(u.y*4.71);
 float y=u.y;
 float leaf=1.-y*y-abs(x)*1.97;
 if(j<.39){
  // fan-shaped ginkgo with shallow lobes along the outer rim
  float cap=1.-length(vec2(x,y-.027))+.029*sin(atan(x,y)*21.);
  float base=.91*(y+.661)-abs(x)*1.6;
  leaf=min(cap,base)-.19*smoothstep(.43,.91,y)*exp(-abs(x)*36.);
 }
 float edge=.046+.013*dist;
 float stem=max(0.,1.-abs(u.x+.041*y)*30.)*smoothstep(.55,.63,-y)*(1.-smoothstep(.99,1.31,-y));
 float painted=max(smoothstep(-edge,edge,leaf),stem);
 float amber=fract(r.x*53.91+r.y*.668);
 vec3 dry=mix(vec3(.122,.044,.012),vec3(.501,.239,.042),amber);
 if(j<.39) dry=mix(dry,vec3(.559,.34,.049),.6);
 dry*=.76+.23*cos(x*4.)+.12*step(0.,x)+.14*exp(-abs(x)*23.)+.047*sin(y*27.-abs(x)*13.);
 float fade=1.-smoothstep(11.,29.,dist);
 return mix(albedo*(1.-.29*fade*smoothstep(-.218,.12,leaf)),dry,painted*fade);
}
