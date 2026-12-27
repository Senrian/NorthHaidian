shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D panels : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D scenes : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D cedar : source_color, filter_linear_mipmap, repeat_enable;
uniform bool has_paintings = false;
varying vec3 wp;

void vertex() {
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	vec3 shade=texture(panels,UV).rgb;
	// The first four reserves contain scenery. Constrain the painted insert
	// to the central lobed cartouche; do not overprint the gilt outline.
	if (has_paintings && UV.y<.25) {
		vec2 sheet=UV*vec2(2.,8.);
		vec2 xy=(fract(sheet)-vec2(.5))*vec2(1024.,256.);
		vec2 q=abs(xy);
		float width=mix(305.,275.,smoothstep(3.,34.,q.y));
		width=mix(width,256.,smoothstep(35.,55.,q.y));
		width=mix(width,221.,smoothstep(58.,81.,q.y));
		float edge=min(width-q.x,81.-q.y);
		vec2 reserve=clamp(xy/vec2(616.,166.)+vec2(.5),vec2(.005),vec2(.995));
		float k=floor(sheet.x)+2.*floor(sheet.y);
		vec2 source=vec2(73.+reserve.x*1108.,314.*k+4.+reserve.y*304.)/1254.;
		vec3 mist=texture(scenes,source).rgb;
		shade=mix(shade,mist*1.135,smoothstep(-.15,1.2,edge));
	}
	float grain=texture(cedar,vec2(wp.x*.284+wp.z*.377,wp.y*1.26+wp.z*.118)).r;
	shade*=.81+.41*grain;
	ALBEDO=shade;
	float metal=smoothstep(.16,.55,shade.r-shade.b)*smoothstep(.08,.29,shade.g);
	ROUGHNESS=clamp(.75-.23*grain-.17*metal,.37,.88);
	METALLIC=.115*metal;
	SPECULAR=.31;
	EMISSION=shade*.089;
}
