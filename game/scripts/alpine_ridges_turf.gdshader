shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float season=0.;
uniform float wet=0.;
varying vec3 ink;
varying float part;
varying float age;
void vertex(){
	vec3 base=MODEL_MATRIX[3].xyz;
	vec2 p=base.xz+vec2(3220.,9172.);
	part=COLOR.a;
	age=INSTANCE_CUSTOM.g;
	float reach=part<.16?53.:39.;
	float fade=1.-smoothstep(reach*.631,reach,distance(base,CAMERA_POSITION_WORLD));
	float phase=dot(p,vec2(.749,.241))-(2.4+.73*wet)*TIME;
	float gust=.479+.267*sin(phase)+.15*sin(1.73*phase+1.41)+.163*sin(p.y*1.93+TIME*4.08);
	float bend=.423*gust*pow(max(.0,VERTEX.y),1.744);
	vec3 sway=vec3(.813,-.21,.38)*bend*(1.+wet*.317);
	VERTEX=(VERTEX+transpose(MODEL_NORMAL_MATRIX)*sway)*fade;
	ink=COLOR.rgb*(.736+.367*INSTANCE_CUSTOM.r);
	if(part<.16){
		float dry=clamp(.324*season+.665*age+.23*INSTANCE_CUSTOM.b,0.,1.);
		ink=mix(ink*vec3(.749,.911,.661),vec3(1.52,1.25,.529)*ink.g,dry);
		ink*=.716+UV.y*.381;
	}else{
		ink*=.619+.43*smoothstep(.0,.23,VERTEX.y);
	}
}
void fragment(){
	vec3 colour=ink;
	if(dot(NORMAL,VIEW)<0.)NORMAL=-NORMAL;
	if(part<.16){
		colour*=.973+.086*cos((UV.x-.5)*6.28);
	}else if(part<.59){
		colour=mix(colour,vec3(1.55,.84,.231)*ink.g,season*.73*age);
	}else{
		colour*=.917+.112*sin(UV.x*39.+UV.y*2.);
		colour=mix(colour,vec3(.318,.165,.023),season*.467*age);
	}
	ALBEDO=colour*(1.-.26*wet);
	BACKLIGHT=colour*.174;
	SPECULAR=.11+.127*wet;
	ROUGHNESS=.884-.27*wet;
}
