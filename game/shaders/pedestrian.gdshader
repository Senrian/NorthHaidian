shader_type spatial;
render_mode cull_back, diffuse_burley;

uniform sampler2D fabric : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D detail : hint_normal, filter_linear_mipmap;
uniform int outfit;
instance uniform vec3 coat;
instance uniform vec3 pants;
instance uniform vec4 left_pose;
instance uniform vec4 right_pose;
instance uniform vec4 body;
instance uniform float offset;

varying float height;

mat2 turn(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat2(vec2(c,s),vec2(-s,c));
}

void vertex() {
	// RGB stores independent weights for free arms, legs and upper torso.
	vec3 p = VERTEX;
	height = p.y;
	float side = p.x < 0.0 ? -1.0 : 1.0;
	float phase = TIME * 1.41 + offset;
	float spine = COLOR.b;
	float lean = 0.005 * sin(phase) * spine;
	float twist = 0.014 * sin(phase * 0.76) * spine;
	float angle = 0.0;
	float head = smoothstep(1.49,1.63,p.y);
	if (body.w > 0.0) {
		vec4 leg = side < 0.0 ? left_pose : right_pose;
		float weight = COLOR.g;
		if (weight > 0.0) {
			// Rotate the lower limb from the ankle up, blending across each joint.
			float ankle = leg.z * (1.0 - smoothstep(0.060,0.169,p.y));
			float knee = leg.y * (1.0 - smoothstep(0.433,0.562,p.y));
			vec2 a = vec2(0.090,0.0);
			vec2 k = vec2(0.515,0.0);
			vec2 h = vec2(0.940,0.0);
			vec2 foot = a + turn(ankle)*(p.yz - a);
			vec2 shin = k + turn(knee)*(foot - k);
			p.yz = mix(p.yz,h + turn(leg.x)*(shin - h),weight);
			angle += (ankle + knee + leg.x)*weight;
			// Bring the feet under the hips during single support.
			p.x -= side * (outfit == 1 ? 0.015 : 0.044) * (1.0-smoothstep(0.09,0.91,height));
		}
		if (COLOR.r > 0.0) {
			float swing = leg.w;
			float elbow = (-0.08 - max(0.0,-swing)*0.38) * (1.0-smoothstep(1.11,1.28,height));
			vec2 e = vec2(1.19,-0.031);
			vec2 s = vec2(1.493,-0.018);
			vec2 wrist = e + turn(elbow)*(p.yz - e);
			p.yz = mix(p.yz,s + turn(swing)*(wrist - s),COLOR.r);
			angle += (swing + elbow)*COLOR.r;
		}
		p.x += body.y * smoothstep(0.12,0.90,height);
		p.y += body.x;
		twist += body.z * (spine + COLOR.r * (1.0-spine)) * (1.0 - head*0.84);
		lean += 0.019 * spine;
	}
	twist += head * (0.066 * sin(phase*0.64) + 0.055 * cos(phase*0.42));
	p.yz = vec2(0.94,0.0) + turn(lean) * (p.yz - vec2(0.94,0.0));
	p.xz = turn(twist) * p.xz;
	VERTEX = p;
	mat2 pitch = turn(angle + lean);
	mat2 yaw = turn(twist);
	NORMAL.yz = pitch * NORMAL.yz;
	NORMAL.xz = yaw * NORMAL.xz;
	TANGENT.yz = pitch * TANGENT.yz;
	TANGENT.xz = yaw * TANGENT.xz;
	BINORMAL.yz = pitch * BINORMAL.yz;
	BINORMAL.xz = yaw * BINORMAL.xz;
}

void fragment() {
	vec3 c = texture(fabric,UV).rgb;
	float lightness = dot(c, vec3(0.21,0.72,0.07));
	// The cream pullover has warm highlights. Use chroma to isolate exposed skin.
	float redness = (c.r - c.g) / max(c.r,0.019);
	float neutral = 1.0 - smoothstep(0.172,0.322,redness);
	float top = smoothstep(0.875,0.955,height) * (1.0 - smoothstep(1.55,1.62,height)) * neutral;
	float lower = smoothstep(0.115,0.177,height) * neutral;
	if (outfit == 0) {
		top *= 1.0 - smoothstep(0.031,0.079,lightness);
		lower *= 1.0 - smoothstep(0.885,0.962,height);
		c = mix(c,coat * (0.25 + lightness*46.0),top);
		c = mix(c,pants * (lightness*7.2),lower*(1.0-top));
	} else {
		float cutoff = outfit == 1 ? 1.13 : (outfit == 3 ? 1.09 : 0.958);
		float mask = outfit == 2 ? smoothstep(0.04,0.15,lightness) : smoothstep(0.114,0.312,lightness);
		if (outfit == 4) {
			mask = smoothstep(0.17,0.33,lightness) * smoothstep(-0.04,0.016,c.r-c.b);
		}
		top *= mask;
		lower *= (1.0 - smoothstep(cutoff-0.04,cutoff+0.05,height)) * (1.0-top);
		c = mix(c,coat * lightness * (outfit == 2 ? 4.6 : 1.15),top);
		c = mix(c,pants * lightness * (outfit == 1 ? 35.0 : 4.3),lower*0.72);
	}
	ALBEDO = c;
	NORMAL_MAP = texture(detail,UV).rgb;
	NORMAL_MAP_DEPTH = 0.66;
	ROUGHNESS = 0.78;
	SPECULAR = 0.25;
}
