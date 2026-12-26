shader_type spatial;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	vec2 uv=(local.xz-vec2(2.167,1.093))/vec2(2.531,1.677);
	vec2 gap=(vec2(.5)-abs(uv))*vec2(2.531,1.677);
	float edge=min(gap.x,gap.y);
	vec3 navy=vec3(.026,.053,.064);
	vec3 clay=vec3(.231,.052,.027);
	vec3 flax=vec3(.447,.269,.113);
	vec3 mist=vec3(.441,.41,.298);
	vec3 c=clay;
	vec2 p=abs(fract(uv*vec2(9.,6.)+.5)-.5);
	float a=p.x+p.y;
	float b=max(p.x,p.y);
	if(a<.36)c=navy;
	if(abs(a-.32)<.018||abs(a-.244)<.016||a<.082)c=flax;
	if(a>.816||b<.033)c=mist;
	if(edge<.2) {
		c=navy;
		if(abs(edge-.183)<.007||abs(edge-.029)<.007||abs(edge-.152)<.003||abs(edge-.049)<.003)c=flax;
		float u=(gap.x<gap.y?uv.y*9.:uv.x*14.);
		float d=abs(fract(u+.5)-.5)+abs(edge-.099)*7.;
		if(d<.325)c=flax;
		if(d<.24)c=clay;
		if(d<.078)c=mist;
	}
	float thread=sin(uv.x*4151.)*sin(uv.y*2741.);
	float fade=1.-smoothstep(.001,.013,max(fwidth(uv.x),fwidth(uv.y)));
	float dust=fract(sin(dot(floor(uv*vec2(1341.,970.)),vec2(12.9898,78.233)))*4358.5453);
	ALBEDO=c*(.935+fade*(.185*thread+.35*(dust-.5))+.057*sin(uv.y*37.));
	ROUGHNESS=.94;
}
