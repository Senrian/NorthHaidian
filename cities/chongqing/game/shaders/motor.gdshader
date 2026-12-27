shader_type spatial;
render_mode diffuse_burley;
uniform float glow=0.;
void fragment(){
	ALBEDO=COLOR.rgb;
	EMISSION=COLOR.rgb*COLOR.a*(.24+glow*4.5);
	ROUGHNESS=.3;
	METALLIC=.29;
}
