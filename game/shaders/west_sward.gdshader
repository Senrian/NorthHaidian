shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
uniform sampler2D grid:filter_linear,repeat_disable;
uniform float reach=30.;
uniform float season=0.;
varying vec3 color;
float hash(vec2 p){
 vec3 q=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
void vertex(){
 vec2 cell=round(MODEL_MATRIX[3].xz/.391);
 float seed=hash(cell);
 vec2 p=(cell+vec2(seed,hash(cell.yx+9.))-.5)*.391;
 float a=seed*6.283;
 vec2 turn=vec2(sin(a),cos(a));
 vec2 local=vec2(dot(VERTEX.xz,turn),dot(VERTEX.xz,vec2(-turn.y,turn.x)));
 vec2 base=p+local*(1.-.49*UV.y);
 vec2 q=(base+vec2(7952.,2620.))*.5;
 vec2 grid_size=vec2(3073.,2049.);
 vec4 datum=textureLod(grid,(q+.5)/grid_size,0.);
 float ht=dot(datum.rg,vec2(1.9921875,510.));
 float road=datum.b*25.5;
 float fade=1.-smoothstep(reach*.68,reach,length(p-CAMERA_POSITION_WORLD.xz));
 float border=smoothstep(2.6,4.4,road+seed*.45);
 float wild=sin(p.x*.63+p.y*.23)*sin(p.y*.91-p.x*.15);
 float grass=1.-smoothstep(85.,168.,length(p+vec2(6490.,860.)));
 float glade=1.-smoothstep(13.,47.,length(p+vec2(4920.,2190.)));
 glade=max(glade,1.-smoothstep(17.,47.,length(p+vec2(4650.,1370.))));
 glade=max(glade,1.-smoothstep(25.,57.,length(p+vec2(7110.,1790.))));
 float cover=max(max(grass,glade),step(.002,datum.a));
 // Keep the path centre, courtyards and water free of tufts.
 float pond=1.-smoothstep(1.,1.2,length((p+vec2(5910.,2085.))/vec2(159.,87.)));
 cover*=1.-pond*(1.-smoothstep(168.45,168.97,ht));
 cover*=step(-2620.,p.y)*step(p.x,-1808.)*step(p.y,480.);
 float growth=fade*border*cover*(.36+.76*seed+.4*wild+grass*.22)*(1.-.45*datum.a);
 float top=UV.y;
 float wind=sin(dot(p,vec2(.31,.68))+TIME*2.36)+.41*sin(dot(p,vec2(-.61,.11))-TIME*3.09);
 vec2 swing=vec2(.043,.024)*wind*top*top*growth;
 vec3 shift=vec3(p.x+local.x+swing.x,ht-.021+VERTEX.y*growth,p.y+local.y+swing.y);
 if(growth<.038) shift=vec3(p.x,ht-.3,p.y);
 VERTEX=shift-MODEL_MATRIX[3].xyz;
 color=mix(vec3(.105,.176,.045),vec3(.305,.324,.109),clamp(.38+.36*wild+seed*.23,0.,1.));
 color=mix(color,vec3(.479,.383,.132),smoothstep(.84,1.05,seed+season*.32+grass*.07));
 color*=mix(.41,1.30,top)*(.85+.25*UV.x);
 NORMAL=normalize(vec3(turn.x*.5,1.,turn.y*.5));
}
void fragment(){
 NORMAL=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
 ALBEDO=color;
 BACKLIGHT=color*.49;
 ROUGHNESS=.97;
 SPECULAR=.09;
}