shader_type spatial;
uniform sampler2D sheet : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform float dark=0.;
uniform float hour=18.96;

float hand(vec2 p,float theta,float radius,float width,float edge) {
	vec2 dir=vec2(sin(theta),-cos(theta));
	vec2 delta=p-dir*clamp(dot(p,dir),-.047,radius);
	return 1.-smoothstep(width,width+edge,length(delta));
}

void fragment() {
	vec4 a=texture(sheet,UV);
	if (a.a<.4) discard;
	int m=int(floor(COLOR.a*255.+.5));
	vec3 c=pow(COLOR.rgb,vec3(2.2))*a.rgb;
	float power=.21+dark*1.72;
	ROUGHNESS=.56;
	if(m==1) {
		power=.025+dark*.4;
	} else if(m==2) {
		// Dense LED array with slow travelling highlight. Never change the
		// headline underneath a visitor who's trying to read the sign.
		vec2 q=UV*4096.;
		vec2 edge=fwidth(q);
		float scan=.97+.03*cos(q.y*3.14159)*(1.-smoothstep(.2,1.3,edge.y));
		float sheen=smoothstep(.83,1.,sin(UV.x*47.+UV.y*16.-TIME*.68));
		power=(.56+dark*1.23)*scan*(1.+.15*sheen);
		c*=1.06;
	} else if(m==3) {
		vec2 p=UV2-.5;
		float edge=max(.001,length(fwidth(p))*.51);
		float arms=max(hand(p,hour*.52359878,.248,.013,edge),hand(p,hour*6.28318531,.386,.009,edge));
		arms=max(arms,1.-smoothstep(.024,.024+edge,length(p)));
		c=mix(c*mix(vec3(1.),vec3(.48,.79,1.09),dark),vec3(.009,.012,.023),arms);
		power=.08+dark*1.32;
	} else if(m==4) {
		ROUGHNESS=.34;
		METALLIC=.27;
		power=.13+dark*.93;
	} else if(m==5) {
		power=.23+dark*2.53;
	}
	ALBEDO=c*(m==2 ? .46 : .81);
	EMISSION=c*power;
}
