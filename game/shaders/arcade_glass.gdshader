shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_schlick_ggx;
uniform float opacity=.23;
uniform float evening=0.;
uniform float rain=0.;
varying vec3 wp;
void vertex(){
 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
 vec3 incident=normalize(wp-CAMERA_POSITION_WORLD);
 vec3 r=reflect(incident,n);
 float grazing=pow(1.-abs(dot(n,incident)),4.);
 float wind=sin(wp.z*.41+wp.x*.37);
 vec3 sky=mix(vec3(.19,.253,.242),vec3(.37,.57,.80),smoothstep(-.08,.54,r.y));
 sky=mix(sky,vec3(.016,.044,.067),evening);
 float glint=pow(max(0.,dot(normalize(vec3(.732,.49,.611)),r)),52.);
 float crest=.057+.067*sin(r.x*12.+.2*wind)+.026*sin(r.x*59.);
 float silhouette=1.-smoothstep(crest-.047,crest+.05,r.y);
 vec3 forest=mix(vec3(.067,.098,.039),vec3(.031,.053,.029),.5+.5*sin(r.x*166.));
 sky=mix(sky,forest,silhouette*.65);
 ALBEDO=vec3(.072,.122,.126);
 EMISSION=sky*(.418+.64*grazing)+vec3(.53,.457,.302)*glint*(1.-evening);
 ALPHA=clamp(opacity+.41*grazing+.084*rain,.073,.84);
 ROUGHNESS=.134;
 SPECULAR=.72;
}