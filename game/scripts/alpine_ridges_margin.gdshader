shader_type spatial;
render_mode cull_disabled,depth_draw_never,diffuse_burley;
uniform sampler2D humus:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D leaves:source_color,filter_linear_mipmap,repeat_enable;
uniform float wet=0.;
uniform float season=0.;
varying vec2 p;
void vertex(){
	p=VERTEX.xz;
}
void fragment(){
	float d=length(VERTEX);
	vec3 mulch=texture(leaves,p*.497).rgb;
	vec3 dust=texture(humus,mat2(vec2(.61,-.77),vec2(.77,.61))*p*.391).rgb;
	float light=dot(mulch,vec3(.33,.55,.12));
	float t=clamp(UV.x+(.157-light)*.743,.0,1.);
	float cover=smoothstep(.0,.693,t)*(.655+.291*COLOR.b);
	vec3 soil=mix(mulch,dust,COLOR.r)*(.433+.27*COLOR.g);
	ALBEDO=soil*vec3(.791+.113*season,.78,.596)*(1.-.193*wet);
	ALPHA=cover*(1.-smoothstep(23.,39.,d));
	ROUGHNESS=.936-.27*wet;
	SPECULAR=.115;
}
