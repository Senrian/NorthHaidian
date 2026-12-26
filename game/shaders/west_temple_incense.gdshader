shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

// Two very thin wisps merge above the censer. Motion travels upward with
// their own local time, keeping the smoke rooted at the incense sticks.
void fragment() {
	float y = 1.0 - UV.y;
	float x = UV.x - 0.5;
	float phase = TIME * 1.09 - y * 8.8;
	float drift = y * (0.123 * sin(phase) + 0.074 * sin(phase * 1.7 + 1.81));
	float bend = 0.019 * sin(phase * 2.17) + 0.017 * cos(phase * 2.91);
	float radius = 0.008 + y * (0.018 + y * 0.094);
	float left = (x - drift + (1.0 - y) * 0.074 - bend * y) / radius;
	float right = (x - drift - (1.0 - y) * 0.074 + bend * y) / radius;
	float mid = (x - drift) / radius;
	float body = exp(-left*left) + exp(-right*right) + exp(-mid*mid);
	float density = smoothstep(0.004, 0.048, y) * (1.0 - smoothstep(0.068, 0.965, y));
	ALBEDO = vec3(0.61, 0.57, 0.49);
	ALPHA = body * density * (0.093 + 0.026 * sin(phase * 1.7)) * (1.0 - y * 0.56);
}
