shader_type spatial;
// Ground-cover grass tufts drawn as alpha-scissored crossed cards on a MultiMesh.
render_mode cull_disabled, depth_draw_opaque;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float alpha_scissor : hint_range(0.0, 1.0) = 0.38;
uniform float wind_strength = 0.075;
uniform float wind_speed = 1.5;
uniform float wind_scale = 0.30;
uniform vec3 root_tint : source_color = vec3(0.72, 0.78, 0.62);
uniform vec3 backlight_color : source_color = vec3(0.30, 0.34, 0.12);

void vertex() {
	// world position of this tuft decides the phase so neighbouring blades ripple together
	vec3 wp = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float h = clamp(1.0 - UV.y, 0.0, 1.0);
	h *= h;
	float ph = wp.x * wind_scale + wp.z * wind_scale * 0.83 + TIME * wind_speed;
	float gust = sin(ph) + 0.45 * sin(ph * 2.17 + 1.3) + 0.22 * sin(ph * 4.6 + 0.4);
	float sway = gust * wind_strength * h;
	VERTEX.x += sway;
	VERTEX.z += sway * 0.55;
	// normals point up so the lawn shades as one soft surface instead of flat cards
	NORMAL = normalize(vec3(0.0, 1.0, 0.0));
}

void fragment() {
	vec4 c = texture(albedo_tex, UV);
	if (c.a < alpha_scissor) {
		discard;
	}
	float h = clamp(1.0 - UV.y, 0.0, 1.0);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.65));
	ALBEDO = c.rgb * COLOR.rgb * mix(root_tint, vec3(1.0), h) * 1.12;
	ROUGHNESS = 0.94;
	SPECULAR = 0.12;
	BACKLIGHT = backlight_color * (0.35 + 0.65 * h);
}
