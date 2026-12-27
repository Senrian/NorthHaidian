shader_type spatial;
render_mode cull_disabled,unshaded,blend_mix,depth_draw_never,shadows_disabled;
uniform float night=0.;
varying flat float amount;
void vertex() {
	amount=INSTANCE_CUSTOM.w;
}
void fragment() {
	float radius=length(UV*2.-1.);
	ALBEDO=mix(vec3(.014,.008,.004),vec3(.007,.003,.002),night);
	ALPHA=(1.-smoothstep(.1,.996,radius))*amount;
}
