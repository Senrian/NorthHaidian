shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;
float hash(vec2 n){
	vec3 v=fract(vec3(n.xyx)*vec3(.10311,.11369,.13787));
	v+=dot(v,v.yzx+19.19);
	return fract((v.x+v.y)*v.z);
}
float noise(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
void fragment(){
	float t=TIME*2.58;
	vec2 q=vec2(UV.x-.5,1.-UV.y);
	float h=q.y;
	float p=noise(vec2(q.x*7.,h*2.7-t));
	float x=q.x+.193*h*(p-.5);
	float f=noise(vec2(10.*x,h*5.-t*1.91));
	float tip=.02+.85*f+.321*noise(vec2(x*22.,h*7.-t*2.77));
	float v=(.42+.58*tip)*(1.-smoothstep(.11,.502,abs(q.x)))-h*.83-.116;
	ALBEDO=mix(vec3(1.021,.088,.003),vec3(2.7,1.48,.361),smoothstep(.214,.865,v));
	ALPHA=smoothstep(-.052,.157,v)*smoothstep(.0,.136,h)*(1.-smoothstep(.64,.99,h));
}

