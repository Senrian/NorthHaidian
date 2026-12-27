shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain:filter_linear_mipmap,repeat_enable;
uniform float wet=0.;
uniform float season=0.;
varying vec3 pos;
varying float seed;
varying vec3 weights;
varying float kind;
void vertex(){
	vec3 root=MODEL_MATRIX[3].xyz;
	seed=INSTANCE_CUSTOM.y;
	vec3 q=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	weights=COLOR.gba;
	kind=round(8.*COLOR.r);
	float rise=max(VERTEX.y,0.);
	float wind=sin(dot(root.xz,vec2(.758,.462))+TIME*1.78)+.38*sin(dot(root.xz,vec2(1.1,-.69))+TIME*3.54+seed);
	float wake=sin(q.x*2.63-q.z*1.82+TIME*2.34)+.39*sin(q.z*4.3+TIME*3.79);
	// Rotation-invariant wind direction, weighted by distance from the rhizome.
	vec2 sway=wind*vec2(.098,.035)*(1.+.47*wet)*rise*rise;
	VERTEX.xz+=vec2(dot(normalize(MODEL_MATRIX[0].xz),sway),dot(normalize(MODEL_MATRIX[2].xz),sway));
	VERTEX.y+=wake*.0051*smoothstep(-.03,.075,rise);
	VERTEX.y+=kind==1.?UV.y*UV.y*.0097*wind:0.;
	pos=q-root;
	if(kind==2.||kind==5.)VERTEX.y-=season*rise*1.24;
}
void fragment(){
	vec3 c=vec3(.065,.146,.036);
	float back=.16;
	float glitter=.0;
	float rough=.716;
	float dist=length(VERTEX);
	float r=UV.y;
	float n=texture(grain,pos.xz*3.17+seed).b;
	float curl=weights.x;
	if(kind==1.){
		float theta=UV.x*6.283185307;
		vec2 uv=vec2(cos(theta),sin(theta))*r;
		float skin=texture(grain,uv*1.17+seed).b;
		float edge=smoothstep(.848,.985,r+skin*.014);
		float throat=1.-smoothstep(.0,.129,r);
		float veins=abs(sin(theta*10.+.368*r*sin(theta*5.+curl*4.)));
		float w=clamp((.047+dist*.0017)/max(.088,r),.028,.43);
		float main=1.-smoothstep(.0,w,veins);
		float branch=abs(sin(r*59.+veins*1.267+skin*.827));
		float second=(1.-smoothstep(.0,.147,branch))*(1.-smoothstep(6.,21.,dist));
		vec3 young=vec3(.143,.258,.052);
		vec3 blue=vec3(.042,.168,.082);
		vec3 dark=vec3(.033,.113,.047);
		c=mix(mix(blue,dark,curl),young,smoothstep(.38,.86,seed*.41+curl*.81));
		c*=mix(.713,1.162,skin)*(.873+.17*n)*mix(.731,1.115,r);
		c+=vec3(.069,.094,.013)*(.657*main+.347*second+edge*.51+throat);
		float dried=smoothstep(.746,.964,.38*skin+.44*curl+.243*edge+.244*season);
		c=mix(c,vec3(.17,.132,.033),dried);
		float drops=1.-smoothstep(.071,.127,length(uv-vec2(.16*curl,.062)));
		float small=1.-smoothstep(.023,.041,length(uv-vec2(-.057,.219)));
		glitter=max(drops,small)*(1.-smoothstep(3.,10.,dist))*(.34+.66*wet);
		c+=vec3(.088,.136,.132)*glitter;
		back=.263;
		rough=.612;
	}else if(kind==2.){
		float folds=abs(sin(43.*UV.x+4.*r+weights.z*1.147));
		float rim=smoothstep(.69,.99,r)+.37*smoothstep(.81,1.,abs(UV.x));
		float streak=.029*folds+.061*n;
		vec3 cream=vec3(.973,.819,.663);
		vec3 shell=vec3(.974,.367,.499);
		vec3 pink=vec3(.829,.088,.257);
		float white=smoothstep(.532,.827,seed*.43+curl*.761);
		c=mix(cream,mix(shell,cream,white),smoothstep(.13,.86,r));
		c=mix(c,pink,clamp((.56*rim+.22*r+streak)*(.99-.86*white),0.,1.));
		c*=.881+.073*folds+.117*n;
		back=.371;
		rough=.541;
	}else if(kind==3.){
		c=mix(vec3(.219,.296,.062),vec3(.878,.517,.028),smoothstep(.47,.81,curl));
	}else if(kind==4.){
		c=vec3(.092,.111,.022);
	}else if(kind==5.){
		c=vec3(.944,.502,.013);
	}
	float straw=season*smoothstep(.12,.67,seed*.71+.4*curl);
	c=mix(c,vec3(.206,.135,.043)*(.64+.52*n),straw);
	c*=mix(.783,1.185,weights.y)*(.871+.236*seed);
	if(dot(NORMAL,VIEW)<0.)NORMAL=-NORMAL;
	ALBEDO=c*(1.-wet*.145);
	ROUGHNESS=clamp(rough-wet*.239-glitter*.51,.052,.91);
	SPECULAR=.19+glitter*.529+.117*wet;
	BACKLIGHT=c*back;
}
