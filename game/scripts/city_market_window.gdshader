shader_type spatial;
render_mode blend_mix,depth_draw_never,cull_disabled,specular_schlick_ggx;
uniform sampler2D dust:repeat_enable,filter_linear_mipmap;
uniform float wet=0.;
varying vec3 pt;
varying vec3 n;
void vertex(){
	pt=VERTEX;
	n=NORMAL;
}
void fragment(){
	vec2 q=abs(n.x)>.734?pt.zy:pt.xy;
	float facing=dot(NORMAL,VIEW);
	NORMAL=facing<0.?-NORMAL:NORMAL;
	float fresnel=pow(1.-clamp(abs(facing),.0,1.),3.);
	float salt=texture(dust,q*vec2(.693,.463)).r;
	float water=texture(dust,q*vec2(3.482,.427)).r;
	float trail=wet*smoothstep(.642,.731,water*.91+.09*salt);
	vec3 clear=mix(vec3(.157,.221,.241),vec3(.441,.484,.492),fresnel);
	ALBEDO=clear*(.72+.617*salt);
	ROUGHNESS=clamp(.097+.071*salt-.057*trail,.052,.214);
	SPECULAR=.686;
	METALLIC=.184;
	ALPHA=clamp(.077+.286*fresnel+.108*trail+.031*salt,.053,.562);
}
