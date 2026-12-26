shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// The original artwork is already mipmapped. Preserve anisotropy along
// the paper for oblique views and let fine strokes fade at a distance.
uniform sampler2D page : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

void fragment() {
	vec2 texel = UV * vec2(textureSize(page, 0));
	float scale_px = max(length(dFdx(texel)), length(dFdy(texel)));
	float close_view = 1.0 - smoothstep(1.25, 4.5, scale_px);
	vec3 paper = texture(page, UV, -0.19 * close_view).rgb;
	if (close_view > 0.0) {
		// Restore a little local ink contrast at reading distance. Limit
		// both signs of the correction to prevent halos on yellowed pages.
		float lod = 1.0 + log2(max(1.0, scale_px));
		vec3 average = textureLod(page, UV, lod).rgb;
		float edge = dot(paper - average, vec3(0.2126, 0.7152, 0.0722));
		paper += vec3(clamp(edge * 0.21, -0.051, 0.039) * close_view);
	}
	ALBEDO = clamp(paper, vec3(0.0), vec3(1.0));
	ROUGHNESS = 0.84;
	SPECULAR = 0.30;
}
