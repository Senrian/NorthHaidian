shader_type canvas_item;
render_mode unshaded;
void fragment() {
	vec2 point = (SCREEN_UV - vec2(0.5)) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x,1.0);
	vec2 p = abs(point);
	float radial = length(vec2(max(0.0,p.x - 0.217),p.y));
	float edge = smoothstep(0.341,0.486,radial);
	float rim = smoothstep(0.487,0.494,radial);
	float tick = (1.0 - smoothstep(0.0004,0.0018,min(p.x,p.y))) * smoothstep(0.062,0.074,length(p)) * (1.0 - smoothstep(0.097,0.108,length(p)));
	COLOR = vec4(vec3(0.019,0.022,0.018),clamp(0.419*edge + 0.54*rim + 0.457*tick,0.0,0.96));
}
