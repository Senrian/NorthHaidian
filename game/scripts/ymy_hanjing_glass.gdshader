shader_type spatial;
render_mode blend_mix,cull_disabled,depth_draw_never,unshaded;
uniform sampler2D drawing : filter_linear_mipmap_anisotropic,repeat_disable;
void fragment(){
	float ink=texture(drawing,UV).r;
	float edge=pow(1.-abs(dot(NORMAL,VIEW)),2.);
	float line=min(1.,ink*1.91);
	float opacity=.089+edge*.166;
	ALBEDO=mix(vec3(.552,.747,.794),vec3(.008,.015,.019),line);
	ALPHA=min(.982,opacity+.921*line);
}
