shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float night=0.;
uniform float wet=0.;
varying vec3 wp;
float hash(vec2 p) {
	vec3 t=fract(p.xyx*vec3(.1031,.1177,.1955));
	t+=dot(t,t.yzx+23.7);
	return fract((t.x+t.y)*t.z);
}
void vertex() {
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment() {
	vec3 base=COLOR.rgb;
	float mode=COLOR.a;
	vec3 al;
	vec3 light=vec3(0.);
	float rough=.78;
	vec2 perturb=vec2(0.);
	if(mode>.91) {
		vec2 p=UV*vec2(3.83,3.4);
		vec2 f=fract(p);
		float dist=length(fwidth(p));
		float detail=1.-smoothstep(.27,1.1,dist);
		float shade=hash(floor(p));
		float cap=1.-smoothstep(.13,.26,abs(f.x-.5));
		float groove=.5+.5*cos(p.x*6.283185);
		float lip=smoothstep(.73,.98,f.y)-smoothstep(.97,1.,f.y);
		float edge=1.-smoothstep(.012,.06,f.y);
		float shape=.67+groove*.38+cap*.46+lip*.32-edge*.5+shade*.19;
		float sculpt=mix(1.,shape,detail);
		vec3 grime=texture(rock,UV*.265).rgb;
		al=base*sculpt*(.65+grime*1.95);
		light=al*vec3(.57,.36,.24)*night;
		light+=vec3(1.,.385,.065)*night*exp(-max(UV.y,0.)*2.95)*.23*sculpt;
		rough=.55-.25*wet+.08*shade;
		perturb=vec2(sin(p.x*6.283185)*.39-cap*sin(p.x*12.56637)*.76,-lip*.44+edge*.5)*detail;
	} else if(mode>.71) {
		vec3 dust=texture(rock,UV*.34).rgb;
		al=base*(.69+1.68*dust);
		light=al*vec3(.77,.41,.19)*night;
	} else {
		vec3 surface=texture(rock,UV*.17).rgb;
		vec3 fine=texture(rock,UV*.416+vec2(.24,.27)).rgb;
		perturb=(texture(rock_n,UV*.17).xy-.5)*2.45;
		perturb+=(texture(rock_n,UV*.416+vec2(.24,.27)).xy-.5)*.76;
		float seep=.68+.32*sin(wp.x*.9+wp.y*.33);
		float wet_edge=smoothstep(34.,39.,wp.x)*(1.-smoothstep(52.,56.,wp.x));
		al=base*(.16+surface*3.8+fine*.64)*(.82+.22*seep);
		al*=mix(vec3(1.),vec3(.77,.81,.78),wet_edge);
		float pool=exp(-abs(wp.y-20.8)*.29)+exp(-abs(wp.y-7.)*.32);
		float flood=pow(.5+.5*sin(wp.x*.79+sin(wp.y*.33)),4.);
		light=night*al*(vec3(.18,.13,.09)+vec3(.17,.72,.72)*wet_edge*pool+vec3(.93,.49,.18)*(.12+flood)*.72);
		rough=.75-.22*wet-.23*wet_edge;
	}
	vec3 n=normalize(NORMAL);
	vec3 pu=dFdx(VERTEX);
	vec3 pv=dFdy(VERTEX);
	vec2 tx=dFdx(UV);
	vec2 ty=dFdy(UV);
	vec3 side=cross(pv,n);
	vec3 down=cross(n,pu);
	vec3 tangent=side*tx.x+down*ty.x;
	vec3 bitan=side*tx.y+down*ty.y;
	float scl=inversesqrt(max(1e-8,max(dot(tangent,tangent),dot(bitan,bitan))));
	NORMAL=normalize(n+scl*(perturb.x*tangent+perturb.y*bitan));
	ALBEDO=al;
	ROUGHNESS=rough;
	EMISSION=light;
}
