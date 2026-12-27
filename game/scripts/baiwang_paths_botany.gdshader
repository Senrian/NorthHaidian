shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float wet=0.;
uniform float season=0.;
uniform bool litter=false;
varying vec3 ink;
varying float part;
varying float age;
void vertex(){
	vec3 base=MODEL_MATRIX[3].xyz;
	vec2 anchor=base.xz+vec2(1550.,95.);
	vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float reach=distance(base,CAMERA_POSITION_WORLD);
	float cutoff=litter?14.9:35.;
	float amount=1.-smoothstep(cutoff*.682,cutoff,reach);
	age=INSTANCE_CUSTOM.g;
	part=COLOR.a;
	ink=COLOR.rgb*(.764+.353*INSTANCE_CUSTOM.r);
	if(!litter){
		float speed=1.72+.274*wet;
		float wave=sin(dot(anchor,vec2(.774,.314))-TIME*speed);
		float ripple=sin(dot(anchor,vec2(.131,.87))+TIME*2.97);
		float bend=(.64*wave+.29*ripple+.283)*pow(max(.0,VERTEX.y),1.72);
		world.xz+=vec2(.158,.084)*bend*(.827+.372*wet);
		world.y-=.047*abs(bend);
		ink*=.76+.29*smoothstep(.0,.267,VERTEX.y);
	}
	VERTEX=VERTEX*amount+transpose(MODEL_NORMAL_MATRIX)*(world-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz)*amount;
}
void fragment(){
	vec3 pigment=ink;
	if(part<.1){
		pigment*=mix(vec3(.826,.77,.657),vec3(1.119,.893,.731),age);
		pigment*=1.-.244*abs(2.*UV.x-1.);
	}else if(part<.3){
		float scale=sin(17.*UV.x+4.3*UV.y);
		pigment*=.883+.106*scale;
	}else if(part<.6){
		float midrib=1.-smoothstep(.014,.064,abs(UV.x-.5));
		pigment*=.938+.215*midrib;
		float amber=smoothstep(.189,.985,age)*season;
		pigment=mix(pigment,vec3(1.59,.871,.23)*pigment.g,amber*.863);
	}else if(part<.77){
		float vein=sin(24.*UV.x+1.89*UV.y);
		pigment*=.913+.091*vein;
		pigment=mix(pigment,vec3(.231,.111,.029),season*.687*age);
	}
	if(dot(NORMAL,VIEW)<0.)NORMAL=-NORMAL;
	ALBEDO=pigment*(1.-.236*wet);
	ROUGHNESS=.796-.241*wet;
	SPECULAR=.137+.145*wet;
}
