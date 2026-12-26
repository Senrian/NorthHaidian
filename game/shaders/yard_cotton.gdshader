shader_type spatial;
render_mode cull_disabled;
uniform vec3 dye : source_color;
uniform float offset;
void vertex(){
 float height=UV.y;
 float x=VERTEX.x;
 VERTEX.y+=.016*sin(42.*x+height*2.5)+.029*cos(19.2*x+height+offset)+height*height*(.112*sin(TIME*1.369+offset+height*3.+x*4.1)+.073*sin(TIME*2.04+offset*.767+x*11.1));
 VERTEX.z+=.012*cos(x*24.8+offset)*height;
}
void fragment(){
 vec2 p=fract(UV*vec2(8.,19.33))-.5;
 float stitch=1.-smoothstep(.021,.05,abs(abs(p.x)+abs(p.y)-.33));
 vec2 edge=min(UV,1.-UV);
 float hem=step(min(edge.x,edge.y*2.),.038);
 ALBEDO=mix(dye,vec3(.695,.621,.419),clamp(stitch*.493+hem*.55,0.,1.))*(.949+.122*sin(UV.x*20.6+UV.y*2.77));
 ROUGHNESS=.947;
 if(!FRONT_FACING) NORMAL=-NORMAL;
}
