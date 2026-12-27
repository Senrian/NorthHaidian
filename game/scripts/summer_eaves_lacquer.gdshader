shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D cedar: source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D patina: source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D fibres: hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 pigment:source_color;
uniform bool seat=false;
varying vec3 pos;

void vertex() {
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	// The horizontal seat planks supply metric UVs. The round columns have
	// a continuous world-space stain, even across the cylinder's UV seam.
	float track=seat?UV.x:(pos.x*.804+pos.z*.557);
	float along=seat?UV.y:pos.y;
	vec2 uv=seat?vec2(along,track):vec2(track,along);
	vec2 timber=uv*vec2(.862,.222);
	vec3 grain=texture(cedar,timber).rgb;
	vec3 worn=texture(patina,uv*vec2(1.46,.822)+pos.xz*.087).rgb;
	float rub=texture(patina,uv.yx*vec2(1.268,6.643)).g;
	float pore=texture(patina,uv*vec2(19.113,4.776)).g;
	float haze=texture(patina,uv*vec2(.327,.243)+pos.zx*.061).r;
	// Rubbed-through corners and the scuffed strip along the front of a
	// bench are more polished but have lost some of their vermilion.
	float edge=seat?smoothstep(.171,.23,abs(along)):0.;
	float foot=seat?0.:1.-smoothstep(.29,1.641,pos.y);
	float polish=seat?(.347+.64*edge):(.171+.343*foot);
	float scratch=texture(cedar,timber*vec2(4.19,2.48)).r;
	float streak=clamp(.52*grain.r+.15*rub+.33*scratch,0.,1.);
	float fissure=1.-smoothstep(.161,.283,streak);
	float mottling=(.61-grain.r)*.34+(.47-worn.r)*.485+(.46-pore)*.379;
	float flake=smoothstep(.354,.488,mottling+polish*.161+fissure*.106);
	float fade=clamp(.21*mottling+polish*.167+.154*fissure,.0,.49);
	vec3 tint=pigment.rgb*(.707+.246*grain.r+.389*worn.g+.238*haze);
	vec3 amber=vec3(.281,.128,.059)*(.56+.887*grain.r);
	vec3 bare=vec3(.427,.248,.119)*(.66+.53*streak);
	ALBEDO=mix(mix(tint,amber,fade),bare,flake*.814);
	ALBEDO*=1.-.353*fissure-.186*foot*(1.-worn.r);
	ALBEDO+=vec3(.0038,.0031,.0021);
	NORMAL_MAP=texture(fibres,timber).rgb;
	NORMAL_MAP_DEPTH=.077+.211*flake+.118*fissure;
	ROUGHNESS=clamp(.398+.168*(.651-streak)+.231*mottling+.303*flake-.07*polish,.263,.849);
	CLEARCOAT=.412*(1.-flake);
	CLEARCOAT_ROUGHNESS=.287+.147*(1.-pore);
	SPECULAR=.369;
	EMISSION=ALBEDO*.027;
}
