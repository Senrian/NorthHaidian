shader_type spatial;
render_mode cull_disabled,diffuse_burley;
uniform sampler2D leaf : source_color, filter_linear_mipmap;
uniform sampler2D cut : filter_linear_mipmap;
uniform float night=0.;
void vertex() {
	VERTEX.x+=sin(TIME*1.4+VERTEX.z*1.7+VERTEX.x*1.3)*.055*UV.y;
	VERTEX.z+=cos(TIME*1.1+VERTEX.y*1.9)*.035*UV.y;
}
void fragment() {
	vec3 tint=texture(leaf,UV).rgb*COLOR.rgb;
	ALPHA=texture(cut,UV).r;
	ALPHA_SCISSOR_THRESHOLD=.34;
	ALBEDO=tint;
	ROUGHNESS=.68;
	EMISSION=tint*vec3(.43,.46,.22)*night;
}
