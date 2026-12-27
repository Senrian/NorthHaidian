shader_type spatial;
render_mode cull_back, diffuse_burley;
// The Mint mesh shares the pedestrian rest pose and its painted arm/leg weights.
// Lean at the waist, hinge elbows toward the grips and align the feet to the deck.
uniform sampler2D fabric : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D detail : hint_normal, filter_linear_mipmap;
uniform bool arms_only=false;
uniform float turning=0.;
varying float source_y;
varying float hand;
varying float arm_band;
varying float first_person;
mat2 bend(float angle) {
	float c=cos(angle);
	float s=sin(angle);
	return mat2(vec2(c,s),vec2(-s,c));
}
void vertex(){
	vec3 p=VERTEX;
	source_y=p.y;
	float side=sign(p.x);
	float arm=mix(step(.425,COLOR.r),smoothstep(.1,.72,COLOR.r),smoothstep(1.32,1.488,p.y));
	arm_band=arm;
	float leg=(1.-smoothstep(.783,.973,p.y))*(1.-arm);
	float trunk=(1.-leg);
	float lean=.165+.003*sin(TIME*1.7);
	float knee=1.366*(1.-smoothstep(.442,.571,p.y));
	float torso=trunk*lean*(1.-.64*smoothstep(1.54,1.75,source_y));
	vec2 limb=vec2(.515,0.)+bend(knee-.08*(1.-smoothstep(.081,.17,p.y)))*(p.yz-vec2(.515,0.));
	limb=vec2(.940,0.)+bend(-1.286)*(limb-vec2(.940,0.));
	p.yz=mix(p.yz,limb,leg);
	p.x+=leg*side*(.043*smoothstep(.15,.66,source_y)-.021*(1.-smoothstep(.09,.42,source_y)));
	float elbow=-.697*(1.-smoothstep(1.123,1.275,source_y));
	vec2 wrist=vec2(1.193,-.024)+bend(elbow)*(p.yz-vec2(1.193,-.024));
	wrist=vec2(1.493,-.018)+bend(-.763)*(wrist-vec2(1.493,-.018));
	p.yz=mix(p.yz,wrist,arm);
	p.x+=side*arm*.068*(1.-smoothstep(.869,1.461,source_y));
	p.yz=vec2(.94,0.)+bend(torso)*(p.yz-vec2(.94,0.));
	p=vec3(-p.x*.906,(p.y-.94)*.91+.794,.247-p.z*.91);
	hand=arm*(1.-smoothstep(.95,1.055,source_y));
	// Bend fingers into the grips. Track steering about the real fork pivot.
	vec3 grip=vec3(-side*.292,1.046,-.328);
	p=mix(p,grip+(p-grip)*vec3(.84,.48,.46),arm*(1.-smoothstep(.88,.963,source_y)));
	float steer=turning*arm*(1.-smoothstep(.939,1.398,source_y));
	p.xz=vec2(0.,-.429)+bend(-steer)*(p.xz-vec2(0.,-.429));
	first_person=arm*smoothstep(-.08,.12,-p.z);
	VERTEX=p;
	mat2 pitch=bend(torso+arm*(elbow-.763)+leg*(knee-1.286));
	mat2 yaw=bend(3.14159265-steer);
	NORMAL.yz=pitch*NORMAL.yz;
	NORMAL.xz=yaw*NORMAL.xz;
	TANGENT.yz=pitch*TANGENT.yz;
	TANGENT.xz=yaw*TANGENT.xz;
	BINORMAL.yz=pitch*BINORMAL.yz;
	BINORMAL.xz=yaw*BINORMAL.xz;
}
void fragment(){
	if(arms_only && first_person<.30)discard;
	if(source_y<1.32 && arm_band>.002 && arm_band<.998)discard;
	vec3 c=texture(fabric,UV).rgb;
	float v=dot(c,vec3(.212,.716,.072));
	float neutral=1.-smoothstep(.158,.311,(c.r-c.g)/max(.017,c.r));
	float jacket=smoothstep(.885,.96,source_y)*(1.-smoothstep(1.575,1.627,source_y))*neutral*(1.-smoothstep(.036,.085,v));
	float pants=smoothstep(.117,.18,source_y)*(1.-smoothstep(.89,.959,source_y))*neutral;
	c=mix(c,vec3(.038,.085,.108)*(.416+43.*v),jacket);
	c=mix(c,vec3(.038,.043,.055)*(.25+6.8*v),pants*(1.-jacket));
	c=mix(c,vec3(.014,.017,.019)*(.49+v*3.),hand);
	ALBEDO=c;
	NORMAL_MAP=texture(detail,UV).rgb;
	NORMAL_MAP_DEPTH=.65;
	ROUGHNESS=.72;
	SPECULAR=.25;
}
