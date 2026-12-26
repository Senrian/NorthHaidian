shader_type spatial;
uniform sampler2D earth:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D earth_n:hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D stones:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D stones_n:hint_normal,repeat_enable,filter_linear_mipmap;
uniform float wet=0.;
varying vec2 p;
void vertex(){p=VERTEX.xz+vec2(-11.38,5.473);}
float edge(vec2 a,vec2 b){
	vec2 dir=b-a;
	return length(p-a-dir*clamp(dot(p-a,dir)/dot(dir,dir),0.,1.));
}
void fragment(){
	float d=min(edge(vec2(-3.72,2.438),vec2(-12.73,8.2)),edge(vec2(-12.73,8.2),vec2(-15.51,9.574)));
	d=min(d,edge(vec2(-15.51,9.574),vec2(-15.62,7.93))-.185);
	vec2 uv=p*.361;
	vec3 gravel=texture(stones,uv*1.376).rgb;
	vec3 clay=texture(earth,uv).rgb;
	float broken=gravel.r*1.243+clay.g*.476+.096*sin(p.x*4.461-p.y*1.131);
	float reach=d+broken;
	if(reach>1.13)discard;
	float rim=smoothstep(.773,1.117,reach);
	ALBEDO=mix(clay*1.12,gravel*vec3(.731,.662,.596),rim*.792)*(1.-.263*wet);
	NORMAL_MAP=mix(texture(earth_n,uv).rgb,texture(stones_n,uv*1.376).rgb,rim*.824);
	ROUGHNESS=.914-.358*wet;
	SPECULAR=.264+.106*wet;
}
