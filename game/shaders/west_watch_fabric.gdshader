shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D weave : source_color, repeat_enable, filter_linear_mipmap_anisotropic;

void vertex() {
	float u = UV.x;
	float pulse = 0.5 + 0.5 * sin(TIME * 1.31 + 0.87 * sin(TIME * 0.71));
	float sag = 0.31 + 0.43 * pulse;
	float wave = 9.8 * u - TIME * 8.54;
	float az = UV.y * 6.2831853;
	float folds = sin(az * 6.0 + wave * 0.7) + 0.4 * sin(az * 11.0 + wave);
	VERTEX.xyz += NORMAL * (folds * 0.018 * u);
	VERTEX.y -= u * u * sag + 0.064 * sin(wave) * u;
	VERTEX.x -= u * u * u * sag * sag * 0.34;
	VERTEX.z += (sin(wave * 0.81) * 0.103 + sin(wave * 0.33) * 0.069) * u;
	NORMAL.x += u * (NORMAL.y * sag + 0.233 * cos(wave));
	NORMAL = normalize(NORMAL);
}
void fragment() {
	vec3 cloth = texture(weave, UV * vec2(3.9,2.61)).rgb;
	float joint = fract(UV.x * 5.0);
	float stripe = step(0.5, fract(UV.x * 2.5));
	vec3 tint = mix(vec3(0.775,0.067,0.014),vec3(0.82,0.775,0.639),stripe);
	float seam = step(0.961,joint) + 0.5 * step(0.98,UV.y);
	ALBEDO = tint * (0.694 + 0.39 * cloth.r - 0.196 * seam);
	ROUGHNESS = 0.89;
}
