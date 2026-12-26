shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D flags:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D flags_n:hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D dust:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D dust_n:hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D grit:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D grit_n:hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D weeds:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D weeds_n:hint_normal,repeat_enable,filter_linear_mipmap;
uniform float wet=0.;
varying vec2 pos;
void vertex(){pos=VERTEX.xz-vec2(0.,11.91);}
float hash21(vec2 p){
	vec3 v=fract(p.xyx*vec3(.1271,.1339,.1369));
	v+=dot(v,v.yzx+34.27);
	return fract((v.x+v.z)*v.y);
}
float grain(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),f.x),mix(hash21(i+vec2(0.,1.)),hash21(i+1.),f.x),f.y);
}
float line2(vec2 p,vec2 a,vec2 b){
	vec2 v=b-a;
	return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.));
}
void fragment(){
	vec2 p=pos;
	float w=.5*grain(p*1.6)+.28*grain(p*4.3)+.22*grain(p*11.9);
	float tide=max(abs(p.x)-8.24,abs(p.y+12.06)-8.035);
	if(tide>.48*(w-.43))discard;
	float road=abs(p.x+.047*sin(1.226*p.y))-1.192;
	float stoop=max(abs(p.x)-6.44,abs(p.y+13.57)-1.13);
	float farm=line2(p,vec2(-3.31,-9.67),vec2(3.72,-8.96));
	float shoe=min(road,stoop)+(w-.5)*.38;
	float stone=1.-smoothstep(-.109,.019,shoe);
	float loose=smoothstep(-.09,.26,shoe)*(1.-smoothstep(.302,.638,shoe));
	float walked=min(farm-.77,min(length(p-vec2(-3.31,-9.67)),length(p-vec2(3.72,-8.96)))-1.6);
	float cover=smoothstep(-.27,.68,walked)*smoothstep(.136,1.39,shoe+.29*w);
	vec2 uv=p*.422;
	vec2 soil=mat2(vec2(.853,.522),vec2(-.522,.853))*p*.298;
	vec3 diffuse=mix(texture(dust,soil).rgb*.956,texture(weeds,p*.317).rgb*.739,cover);
	vec3 nrm=mix(texture(dust_n,soil).rgb,texture(weeds_n,p*.317).rgb,cover);
	diffuse=mix(diffuse,texture(grit,p*.491).rgb*vec3(.636,.593,.548),loose*.57);
	nrm=mix(nrm,texture(grit_n,p*.491).rgb,loose*.57);
	diffuse=mix(diffuse,texture(flags,uv).rgb*vec3(1.19,1.154,1.102),stone);
	nrm=mix(nrm,texture(flags_n,uv).rgb,stone);
	float dist=max(0.,min(abs(p.y+6.14),abs(abs(p.x)-7.333)));
	float touch=1.-smoothstep(.107,.619+(.5-w)*.13,dist);
	touch*=smoothstep(1.246,2.09,abs(p.x))*smoothstep(3.79,6.27,-p.y);
	float pocket=wet*smoothstep(.432,.681,w+.091*stone);
	ALBEDO=diffuse*(.723+.461*w)*(1.-.386*touch)*(1.-wet*.182-.21*pocket);
	ROUGHNESS=clamp(.976-stone*.243-wet*.217-.272*pocket,.153,.997);
	NORMAL_MAP=nrm;
	NORMAL_MAP_DEPTH=.853;
	SPECULAR=.271+.252*wet;
	AO=1.-touch*.38;
}
