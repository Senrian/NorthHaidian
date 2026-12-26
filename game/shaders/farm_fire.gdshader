shader_type spatial;
render_mode unshaded,cull_disabled,blend_mix,depth_draw_never;
uniform float alive=1.;
float hash(vec2 p){
	vec3 p3=fract(p.xyx*.1031);
	p3+=dot(p3,p3.yzx+33.333);
	return fract((p3.x+p3.y)*p3.z);
}
float f(vec2 p){
	vec2 i=floor(p),w=smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),w.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),w.x),w.y);
}
void fragment(){
	float t=TIME*2.93;
	vec2 q=vec2(UV.x*4.62,UV.y*2.78+t);
	float n=f(q)*.59+f(q*2.319)*.272+f(q*4.62)*.138;
	float intensity=UV.y*1.43+(n-.493)*1.21-.31*abs(UV.x*2.-1.);
	vec3 fire=mix(vec3(.87,.028,.001),vec3(1.,.52,.063),smoothstep(.47,1.26,intensity));
	fire=mix(fire,vec3(1.,.866,.59),smoothstep(1.09,1.62,intensity));
	ALBEDO=fire*3.49;
	ALPHA=alive*smoothstep(.22,.67,intensity)*smoothstep(.014,.129,UV.y)*smoothstep(.01,.087,min(UV.x,1.-UV.x));
}
