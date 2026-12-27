shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D sandstone: source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D flecks: source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D relief: hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 place;
varying vec3 norm;
float hash(vec2 p) {
	vec3 v=fract(p.xyx*vec3(.103,.187,.113));
	v+=dot(v,v.yzx+13.521);
	return fract((v.x+v.y)*v.z);
}
void vertex(){
	place=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	norm=MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment(){
	vec2 uv=abs(norm.x)>abs(norm.z)?place.zy:place.xy;
	if (abs(norm.y)>.66) uv=place.xz;
	vec3 base=texture(sandstone,uv*vec2(.33,.436)).rgb;
	float grain=texture(flecks,uv*vec2(.231,.271)+vec2(.13,.96)).r;
	float mottled=texture(flecks,uv*vec2(2.1,2.41)).r;
	vec2 pitch=vec2(1.513,.456);
	vec2 p=uv/pitch;
	float row=floor(p.y);
	p.x+=mod(row,2.)*.5+.056*hash(vec2(row,16.14));
	p.x*=1.+.31*(hash(vec2(row,3.93))-.5);
	vec2 block=floor(p);
	vec2 f=fract(p);
	vec2 dist=min(f,1.-f)*pitch;
	float edge=min(dist.x,dist.y)+.044*(mottled-.29);
	float aa=clamp(max(length(dFdx(uv)),length(dFdy(uv))),.001,.153);
	float joint=1.-smoothstep(.013-aa*.39,.023+aa*.89,edge);
	float lip=1.-smoothstep(.027,.047+aa,edge);
	float light=hash(block);
	float pale=hash(block.yx*1.292);
	vec3 body=vec3(.329,.296,.236)*(.713+.493*light+.25*pale);
	body*=.546+.821*base+.281*grain+.458*mottled;
	body*=1.-.338*lip*float(f.y<.5);
	float wet=1.-smoothstep(.0,1.663,place.y-.382*grain);
	float veil=smoothstep(.543,.783,grain*.81+.283*mottled+wet*.26);
	ALBEDO=mix(body,vec3(.058,.073,.038),veil*.78+wet*.174);
	ALBEDO=mix(ALBEDO,vec3(.091,.082,.063),joint*.825);
	NORMAL_MAP=texture(relief,uv*vec2(.33,.436)).rgb;
	NORMAL_MAP_DEPTH=.546+.23*lip;
	SPECULAR=.197;
	ROUGHNESS=.823+.089*joint;
}
