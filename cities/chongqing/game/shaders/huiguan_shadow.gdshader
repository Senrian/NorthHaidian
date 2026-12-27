shader_type spatial;
// The spill of a warm lamp falls off towards the cut-paper border.
render_mode unshaded,cull_disabled;
uniform vec3 center;
uniform float night=0.;
varying vec3 paper;
void vertex(){
	paper=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-center;
}
float noise(vec2 p){
	vec3 q=fract(p.xyx*vec3(.13521,.5148,.2522));
	q+=dot(q,q.yzx+16.);
	return fract((q.x+q.y)*q.z);
}
void fragment(){
	vec2 uv=paper.xy/vec2(5.,2.25);
	vec2 edge=abs(uv);
	if(edge.x>1.||edge.y>1.)discard;
	float fluct=.99+.014*sin(TIME*9.)+.009*cos(TIME*13.1)+.011*sin(TIME*4.61);
	float lamp=.56+.81*exp(-.82*dot(uv,uv));
	float grain=noise(floor(paper.xy*177.));
	float thread=sin(paper.x*351.)*sin(paper.y*441.)*.019;
	float cloth=.94+.12*grain+thread;
	vec3 color=COLOR.rgb*fluct*lamp*cloth;
	if(paper.z>.044 && paper.z<.107 && paper.y<-.46){
		float ripple=(sin(paper.x*5.3+paper.y*29.1+TIME*1.35)+sin(paper.y*171.-TIME*1.68)+sin(paper.x*1.66-paper.y*71.));
		color*=.88+.12*ripple;
	}
	vec3 frame=vec3(.258,.024,.005)*lamp;
	if(edge.x>.984||edge.y>.962){
		float dash=step(.4,fract((paper.x+paper.y)*6.25));
		color=frame*(1.+dash*.773);
	}
	if(edge.x>.997||edge.y>.991)color=frame*.31;
	ALBEDO=color*mix(1.31,1.025,night);
}
