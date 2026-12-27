shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform sampler2D branch_map:filter_linear_mipmap_anisotropic,repeat_disable;
uniform float wet=0.;
uniform float season=0.;
varying vec4 traits;
varying float height;
varying float seed;
void vertex(){
	traits=COLOR;
	height=VERTEX.y;
	vec3 root=MODEL_MATRIX[3].xyz;
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	seed=fract(dot(root.xz,vec2(.612,.237)));
	float travel=COLOR.a;
	float phase=root.x*.313+root.z*.219;
	float gust=sin(phase+TIME*.819)+.51*sin(phase-TIME*1.712+travel*.972);
	float toss=sin(COLOR.g*17.1+TIME*(2.31+wet*.528)+travel*4.617);
	vec2 sway=vec2(1.,.384)*(.163*gust+.166*toss)*travel*travel;
	sway.y+=.059*travel*sin(TIME*2.937+COLOR.g*4.17+p.y);
	sway*=1.+wet*.49;
	VERTEX.xz+=vec2(dot(normalize(MODEL_MATRIX[0].xz),sway),dot(normalize(MODEL_MATRIX[2].xz),sway));
	VERTEX.y+=length(sway)*travel*.117;
}
void fragment(){
	vec3 light=vec3(.204,.268,.076);
	vec3 dark=vec3(.064,.124,.034);
	vec3 willow=mix(dark,light,traits.g*.734+seed*.221);
	float lightness=.843;
	if(traits.r<.25){
		float tile=round(traits.b*3.);
		vec2 uv=(vec2(mod(tile,2.),floor(tile*.5))+clamp(UV,.003,.997))*.5;
		vec4 art=texture(branch_map,uv);
		if(art.a<.298-.145*smoothstep(13.,68.,length(VERTEX)))discard;
		lightness=art.b*1.066+.087;
		NORMAL=normalize(NORMAL+vec3(art.rg-.5,.072)*.63);
	}else if(traits.r<.72){
		willow=vec3(.109,.081,.039);
	}else{
		lightness=.92+.167*traits.b+.169*(1.-smoothstep(.01,.086,abs(UV.x-.5)));
	}
	vec3 tone=mix(willow,vec3(.317,.212,.039),season*(.41+.38*seed));
	vec3 sun=mat3(VIEW_MATRIX)*vec3(0.,1.,0.);
	if(dot(NORMAL,VIEW)<0.)NORMAL=-NORMAL;
	NORMAL=normalize(mix(NORMAL,sun,.357));
	ALBEDO=tone*lightness*mix(.827,1.172,smoothstep(.53,5.31,height))*(1.-wet*.24);
	BACKLIGHT=ALBEDO*.367;
	ROUGHNESS=.876-.265*wet;
	SPECULAR=.161+.12*wet;
}
