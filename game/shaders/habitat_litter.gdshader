shader_type spatial;
render_mode cull_disabled, diffuse_burley, depth_draw_opaque;
uniform vec3 eye;
uniform float wet;
uniform float season;
varying vec3 pigment;
varying float matter;
varying float seed;
varying float detail;

void vertex(){
 vec3 root=MODEL_MATRIX[3].xyz;
 float dist=distance(root,eye);
 float coverage=1.-smoothstep(8.1,12.4,dist);
 seed=INSTANCE_CUSTOM.y;
 detail=1.-smoothstep(1.8,5.2,dist);
 pigment=COLOR.rgb*(.78+.42*seed)*INSTANCE_CUSTOM.z;
 matter=COLOR.a;
 // Fruiting bodies only appear in a few damp pockets after rain.
 if(matter>.625 && seed<.928-.31*wet)coverage=0.;
 if(matter>.438 && matter<.57){
    float breeze=sin(TIME*2.8+seed*18.+VERTEX.z*15.)*.5+.5;
    VERTEX.y+=.0047*breeze*abs(UV.x)*smoothstep(.25,1.,UV.y)*(1.-wet);
 }
 VERTEX*=coverage;
}
void fragment(){
 float x=abs(UV.x);
 float t=UV.y;
 float micro=sin(UV.x*57.+t*105.)*sin(t*87.-UV.x*92.);
 vec3 base=pigment;
 float gloss=.069;
 if(matter<.16){
   base*=.837+.25*micro*detail;
 }else if(matter<.41){
   base*=.526+t*.64+.236*micro*detail;
   base=mix(base,base*vec3(1.23,.894,.68),season*.46);
 }else if(matter<.59){
   float mid=1.-smoothstep(.018,.068,x);
   float v=sin(47.*(t-.113*x));
   float vein=smoothstep(.71,.964,v)*(1.-x);
   base*=.81+detail*(.314*mid+.212*vein+.136*micro);
   base*=mix(vec3(1.),vec3(1.58,1.149,.636),season*.76);
   BACKLIGHT=base*.137;
 }else if(matter<.91){
   base*=.715+.136*detail*sin(x*138.)+.051*micro;
 }else{
   base*=.921+.07*micro*detail+.163*smoothstep(.79,.94,t);
   gloss=.254;
 }
 if(!FRONT_FACING)NORMAL=-NORMAL;
 ALBEDO=base*(1.-wet*.273);
 ROUGHNESS=.94-gloss-wet*.233;
 SPECULAR=.12+gloss*.39+.126*wet;
}
