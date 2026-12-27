shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec4 clay : source_color;
uniform sampler2D patina : source_color, filter_linear_mipmap, repeat_enable;
uniform float smoothness=.55;
// Pitch runs are in tile units. The actual shell and pendent discs are
// modelled. Reveal the transverse lap and the roll joint at walking distance.
void fragment() {
	vec2 local=fract(UV);
	vec2 span=fwidth(UV);
	float resolved=1.-smoothstep(.13,.56,span.x);
	float layers=1.-smoothstep(.15,.58,span.y);
	float roll=cos(6.2831853*local.x);
	float ridge=smoothstep(-.27,.93,roll);
	float lap=1.-smoothstep(.016,.081,abs(local.y-.061));
	float line=1.-smoothstep(.019,.086,abs(roll-.06));
	float dirt=texture(patina,UV*vec2(.039,.124)).r;
	float variation=fract(sin(dot(floor(UV),vec2(125.36,29.82)))*1343.32);
	// Reconstruct the direction across a row in camera coordinates on the
	// curved octagonal hips, where a single constant tangent is incorrect.
	vec3 a=dFdx(VERTEX);
	vec3 b=dFdy(VERTEX);
	vec2 dx=dFdx(UV);
	vec2 dy=dFdy(UV);
	float det=dx.x*dy.y-dx.y*dy.x;
	vec3 across=(a*dy.y-b*dx.y)*sign(det);
	across/=max(.000001,length(across));
	vec3 n=normalize(NORMAL);
	float profile=sin(local.x*6.283185)*(.25+.51*ridge);
	NORMAL=normalize(n+across*resolved*profile);
	float held=(.892+.133*ridge-.211*line)*mix(.984,1.,layers);
	ALBEDO=clay.rgb*mix(.917,held,resolved)*(.786+.398*dirt)*(1.-.273*lap*layers)*mix(1.,.94+.129*variation,resolved);
	ROUGHNESS=clamp(.938-smoothness*.87+(.48-dirt)*.214+.117*layers*lap,.265,.881);
	SPECULAR=.39;
}
