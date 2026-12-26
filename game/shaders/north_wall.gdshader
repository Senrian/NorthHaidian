shader_type spatial;
render_mode cull_disabled;

// Brushless projection keeps brick courses horizontal on the steep switchbacks.
// The normals are projected back into world space using the dominant facet.
uniform sampler2D masonry : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint = vec3(1.0);
uniform vec2 period = vec2(4.);
uniform float contrast = 1.0;
uniform float strength = 1.0;
varying vec3 world;
varying vec3 face;
varying float above_soil;

// A local approximation of the valley floors from the same height field as
// the road. It runs at vertices only, so baked walls need no terrain sampler.
float ground_level(vec2 p) {
	if (p.y > -6600.) {
		vec2 north = p+vec2(4499.32,6183.67);
		vec2 south = p+vec2(4441.79,6080.49);
		float t = clamp(-dot(south,vec2(.486,.874))/118.,0.,1.);
		float lateral = mix(dot(south,vec2(.930,-.369)),dot(north,vec2(.716,-.698)),t);
		float height = 54.16-dot(south,vec2(.369,.93))*.043;
		float west = max(-lateral-12.,0.);
		float east = max(lateral-12.,0.);
		height += min(west*mix(.269,.575,t)+max(west-13.,0.)*.104,67.);
		height -= min(east*mix(.293,.473,t),7.9);
		height += clamp((east-28.)*.449,0.,23.);
		return height;
	}
	if (p.x < -5818. && p.y < -7890.) return 122.29;
	vec2 b = p+vec2(5577.95,7715.27);
	float x = dot(b,vec2(.1672,-.9859));
	float z = dot(b,vec2(.9859,.1672));
	float h = 135. + clamp(z*.027,-.68,.28)
		+ clamp((-x-12.)*.241,0.,3.7)+clamp((x-12.)*.114,0.,2.);
	float ridge = 136. + min(30.,length(b)*.17);
	if (b.y < -45.) ridge += clamp((-b.y-93.)*.241,0.,15.);
	ridge -= clamp((b.x-176.)*.62,0.,39.);
	return mix(h,ridge,smoothstep(20.,57.,length(b)));
}

void vertex(){
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	face = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	above_soil = abs(face.y) > .78 ? 3.0 : world.y-ground_level(world.xz);
}

// Four corners of a seeded lattice in a single vector. Using local metric
// coordinates keeps small details stable several kilometres from the origin.
float grain(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	vec4 h=fract(vec4(dot(i,vec2(.1731,.2743)))+vec4(.0,.1731,.2743,.4474));
	h=fract((h*29.49+2.14)*h*(h+3.14));
	return mix(mix(h.x,h.y,f.x),mix(h.z,h.w,f.x),f.y);
}

void fragment() {
	vec3 n = FRONT_FACING ? face : -face;
	vec3 an = abs(n);
	bool floor_face = an.y > .68;
	bool x_face = an.x > an.z;
	vec3 u = floor_face ? vec3(1.,0.,0.) : x_face ? vec3(0.,0.,1.) : vec3(1.,0.,0.);
	vec3 v = floor_face ? vec3(0.,0.,-1.) : vec3(0.,1.,0.);
	vec2 st = vec2(dot(world,u),-dot(world,v));
	vec2 uv = st/period;
	vec3 texel = texture(masonry,uv).rgb;
	float shade = dot(texel,vec3(.24,.65,.11));
	vec2 xy = texture(relief,uv).rg*2.-1.;

	// Preserve the original three texture fetches. A rotated weathering sample
	// breaks up the repeating courses of brick without stretching the mortar.
	float patina = texture(masonry,mat2(vec2(.338,.587),vec2(-.587,.338))*uv+vec2(.19,.73)).g;
	vec2 p = st+vec2(4800.,157.);
	float porous = clamp(.47+(patina-.155)*3.82+xy.x*.219,0.,1.);
	float cloud = grain(p*vec2(.298,.362));
	float deposit = grain(p*vec2(2.86,.275)+vec2(.071*xy.x,0.));
	float height = max(above_soil,0.);
	float wall = 1.-smoothstep(.43,.77,an.y);
	float marble = smoothstep(1.4,1.6,tint.r);
	float age = mix(1.,.53,marble);
	float runoff = smoothstep(.44,.798,deposit*.61+cloud*.33+porous*.129)*wall*age;
	float toe = 1.-smoothstep(.06,1.76+cloud*.855,height+(porous-.5)*.76);
	float splash = toe*wall*age;
	float damp = min(.94,.65*splash+.665*runoff);
	float soil = wall*(1.-smoothstep(.0,.62+cloud*.215,height+(porous-.61)*.45));
	float flecks = smoothstep(.41,.78,cloud*.52+porous*.28+deposit*.20+xy.y*.151);
	float lichen = flecks*(.106+.182*splash+.117*runoff)*age;
	float moss = splash*smoothstep(.305,.682,cloud*.43+porous*.39+xy.y*.156+.11*deposit);
	float bloom = max(0.,cloud-.59)*max(0.,porous-.43)*.153;
	float relief_shade = 1.-dot(xy,xy)*.144;
	vec3 raw = mix(vec3(shade),texel,.261);
	vec3 stone = max(vec3(.019),raw*contrast + vec3(.16)*(1.-contrast))*tint;
	stone *= (.779+.326*cloud+.119*porous)*relief_shade;
	stone *= mix(vec3(1.),vec3(.938,.914,.879),wall*age);
	stone *= 1.-damp*vec3(.589,.524,.474);
	stone = mix(stone,vec3(.128,.136,.081),lichen);
	stone = mix(stone,vec3(.051,.063,.028)*(.67+porous*.66),moss*.752);
	stone += bloom*vec3(1.,.911,.742)*age;
	stone *= mix(vec3(1.),vec3(.653,.574,.449),soil);
	ALBEDO = stone*(1.-.196*splash);
	ROUGHNESS = clamp(.814+shade*.27-.263*damp+.108*moss,.57,.995);
	SPECULAR = .227+.062*damp;
	vec3 bump = u*xy.x + v*xy.y;
	bump -= n*dot(n,bump);
	NORMAL = normalize(mat3(VIEW_MATRIX)*(n+bump*strength*(1.-.164*moss-.164*max(.0,1.-wall))));
}
