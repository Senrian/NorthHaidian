shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float night=0.;
void fragment(){
	vec2 q=UV;
	float band=step(.924,q.y)+1.-step(.043,q.y);
	float strand=sin(q.x*117.8+q.y*15.708)*sin(q.y*155.47)*.03;
	float fold=cos(q.x*6.283185);
	vec3 silk=COLOR.rgb*(.85+.19*fold+.13*pow(abs(fold),3.)+strand);
	silk=mix(silk,vec3(.64,.34,.089),band*.74);
	ALBEDO=silk;
	ROUGHNESS=.53+strand;
	RIM=.57;
	RIM_TINT=.65;
	EMISSION=silk*(.335+night*.48)*(.64+.49*pow(abs(fold),3.));
}
