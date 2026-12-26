shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
varying float breeze;
void vertex() {
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float sway=sin(1.9*TIME+p.x*.62+p.z*.39)+.46*sin(3.1*TIME+p.x*2.4);
	breeze = 0.88+0.08*sway+0.09*sin(p.z*0.7+p.x*0.3);
	VERTEX.xz+=VERTEX.y*VERTEX.y*vec2(.064,.017)*sway;
	NORMAL=normalize(vec3(NORMAL.x*.45,1.,NORMAL.z*.45));
}
void fragment(){
	ALBEDO=COLOR.rgb*breeze;
	ROUGHNESS=.86;
}
