shader_type spatial;
render_mode unshaded,cull_back,depth_draw_opaque,shadows_disabled;
uniform sampler2D type_page : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float night=0.;
varying float weight;
void vertex() {
	UV/=vec2(textureSize(type_page,0));
	weight=COLOR.a*2.;
}
void fragment() {
	// A thin high-contrast core remains legible on oblique projecting signs.
	float a=texture(type_page,UV).a;
	float dist=length(VERTEX);
	a*=1.-smoothstep(UV2.x*.81,UV2.x,dist);
	ALBEDO=COLOR.rgb*(.79+night*(.81+weight*1.24));
	ALPHA=a;
	ALPHA_SCISSOR_THRESHOLD=mix(.341,.14,smoothstep(23.,105.,dist));
}
