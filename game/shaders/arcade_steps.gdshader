shader_type spatial;
render_mode diffuse_burley;
uniform float direction=1.;
uniform float speed=.426;
void vertex(){
 // Height follows the tread velocity. The comb plates conceal the return.
 float travel=mod(TIME*speed,.405);
 VERTEX.z-=travel*direction;
 VERTEX.y+=travel*(6.2/14.58)*direction;
}
void fragment(){
 float line=smoothstep(.021,.025,abs(fract(UV.x*46.)-.5));
 vec3 tread=mix(vec3(.048,.056,.061),vec3(.184,.198,.206),line);
 float stripe=max(1.-step(.044,UV.x),step(.956,UV.x));
 stripe=max(stripe,1.-step(.073,UV.y));
 ALBEDO=mix(tread,vec3(.83,.47,.039),stripe);
 ROUGHNESS=.56;
 METALLIC=.43;
}