shader_type spatial;
render_mode cull_disabled;
uniform float reveal=1.;
uniform float shift=0.;
float grain(vec2 v){
	vec3 p=fract(v.xyx*vec3(.1031,.11369,.13787));
	p+=dot(p,p.yzx+19.19);
	return fract((p.x+p.y)*p.z);
}
float noise(vec2 p){
	vec2 f=fract(p),i=floor(p);
	f=f*f*(3.-2.*f);
	return mix(mix(grain(i),grain(i+vec2(1.,0.)),f.x),mix(grain(i+vec2(0.,1.)),grain(i+1.),f.x),f.y);
}
float ridge(vec2 p){
	float z=.54*noise(p)+.28*noise(p*2.)+.124*noise(p*4.267)+.067*noise(p*8.234)+.03*noise(p*17.2);
	return z;
}
void fragment(){
	vec2 uv=UV;
	float fleck=grain(floor(uv*vec2(986.,1496.)));
	float pulp=noise(uv*vec2(6.,9.))+.65*noise(uv*vec2(56.,90.));
	vec3 paper=vec3(.796,.666,.459)*(.87+.086*pulp+.067*fleck);
	vec3 c=paper;
	// Mineral pigment in a red sun, distant crests disappearing into haze.
	float d=length((uv-vec2(.69,.255))*vec2(1.,1.59));
	c=mix(c,vec3(.542,.074,.026)*(.77+.31*fleck),1.-smoothstep(.059,.063,d+.003*fleck));
	vec3 ink=vec3(.018,.042,.035);
	float brush=ridge(uv*vec2(54.,87.));
	for(int i=0;i<5;i++){
		float depth=float(i);
		float x=uv.x*(2.21+.11*depth)+depth*8.19+shift;
		float mountain=ridge(vec2(x,depth*2.42+6.32));
		float edge=.476+depth*.113-.394*mountain;
		edge+=.046*(brush-.5);
		float front=uv.y-edge;
		float wash=(1.-smoothstep(.009,.205,front))*(.29+depth*.098);
		float hatch=ridge(vec2(uv.x*27.+shift+depth+uv.y*.92,uv.y*2.147));
		float alpha=(.57+.76*brush+.24*hatch+hatch*hatch*.39)*wash;
		alpha+=.138*(1.-smoothstep(.002,.007,abs(front)));
		c=mix(c,ink,clamp(alpha*smoothstep(-.004,.002,front),0.,.93));
	}
	float water=smoothstep(.699,.76,uv.y);
	float glint=pow(noise(uv*vec2(14.,332.)),4.);
	c=mix(c,mix(paper,ink,.182+glint*.47),water);
	float bank=uv.y-(.74+.132*noise(vec2(uv.x*3.,17.1))+.162*sin(uv.x*2.77))+.027*(brush-.5);
	c=mix(c,ink,smoothstep(-.005,.007,bank)*(.735+.224*brush));
	for(int i=0;i<17;i++){
		float idx=float(i);
		float x=.016+idx*.0145;
		float high=.043+.053*grain(vec2(idx,8.));
		float y=.784+.089*x-high*.66;
		vec2 rel=vec2(uv.x-x,uv.y-y);
		float silhouette=abs(rel.x+.003*sin(rel.y*126.))-(rel.y+.5*high)*(.147+.146*brush);
		if(rel.y<high*.597 && silhouette<.002 && rel.y>-.53*high)c=mix(c,ink,.837);
	}
	float vignette=clamp(1.12-length((uv-.5)*vec2(.79,.65)),.72,1.);
	vec2 fade=smoothstep(vec2(.019),vec2(.069),min(uv,1.-uv));
	float amount=fade.x*fade.y*smoothstep(.0,.068,reveal*1.24-uv.y+.1*(brush-.5));
	ALBEDO=mix(paper,c,amount)*vignette;
	ROUGHNESS=.888;
}
