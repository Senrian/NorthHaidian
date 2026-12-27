shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform float wet=.0;
uniform float season=.0;
varying vec3 pigment;
varying float part;
varying float age;
void vertex(){
	vec3 base=MODEL_MATRIX[3].xyz;
	vec2 q=base.xz+vec2(470.,0.);
	float fade=1.-smoothstep(34.,53.,distance(CAMERA_POSITION_WORLD,base));
	age=INSTANCE_CUSTOM.g;
	part=COLOR.a;
	float wave=.7*sin(TIME*2.49+q.x*.852)+.29*cos(TIME*3.41+q.y*.973);
	float bow=(.354+.632*wave)*max(.0,VERTEX.y)*max(.0,VERTEX.y)*(.084+.054*wet);
	vec3 gust=vec3(.864,-.123,.477)*bow;
	VERTEX=fade*(VERTEX+transpose(MODEL_NORMAL_MATRIX)*gust);
	pigment=COLOR.rgb*INSTANCE_CUSTOM.r;
}
void fragment(){
	vec3 tint=pigment;
	if(part<.2){
		float central=1.-smoothstep(.022,.113,abs(UV.x-.5));
		tint*=.93+.136*central+.079*sin(UV.x*27.52);
		tint=mix(tint,vec3(1.141,.876,.246)*tint.g,season*.618*age);
	}else{
		float rib=sin((UV.x+.037*sin(UV.y*4.812))*41.);
		float signal=(1.-smoothstep(.064,.191,abs(UV.x-.5)))*(1.-smoothstep(.14,.72,UV.y));
		tint=mix(tint,vec3(.679,.426,.071),signal*.761);
		tint*=.939+.11*rib+.126*UV.y;
		tint=mix(tint,vec3(.319,.16,.042),season*.826);
	}
	if(dot(NORMAL,VIEW)<0.)NORMAL=-NORMAL;
	ALBEDO=tint*(1.-.221*wet);
	BACKLIGHT=tint*.199;
	SPECULAR=.137+wet*.153;
	ROUGHNESS=.81-.263*wet;
}
