shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
varying vec3 world;
varying float roof;
void vertex(){
	world=VERTEX;
	roof=NORMAL.y;
}
void fragment(){
	vec2 at=vec2(world.x+world.z,world.y)/vec2(1.65,2.84);
	vec2 cell=abs(fract(at)-.5);
	vec2 px=max(vec2(.005),fwidth(at));
	float glass=(1.-smoothstep(.31-px.x,.31+px.x,cell.x))*(1.-smoothstep(.26-px.y,.26+px.y,cell.y));
	float v=fract(sin(dot(floor(world.xz*.022),vec2(43.3,77.1)))*543.1234);
	vec3 tint=mix(vec3(.195,.216,.25),vec3(.51,.46,.379),v);
	vec3 wall=mix(tint,vec3(.07,.107,.14),glass*.91);
	ALBEDO=mix(wall,vec3(.18,.198,.208),roof)*(.63+.37*smoothstep(0.,25.,world.y));
	ROUGHNESS=.79;
	SPECULAR=.18;
}
