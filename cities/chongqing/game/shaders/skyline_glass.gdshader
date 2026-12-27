shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform float dark=0.;

void fragment(){
	if(!FRONT_FACING) NORMAL=-NORMAL;
	float angle=abs(dot(VIEW,NORMAL));
	float grazing=pow(1.-clamp(angle,0.,1.),3.);
	float high=smoothstep(.0,1.,UV.y);
	vec3 tint=mix(vec3(.27,.48,.55),vec3(.17,.271,.422),high);
	ALBEDO=tint;
	METALLIC=.16;
	SPECULAR=.58;
	ROUGHNESS=.133;
	EMISSION=mix(vec3(.016,.044,.071),vec3(.348,.217,.088),high)*dark;
	ALPHA=.091+.26*grazing+.045*high;
}
