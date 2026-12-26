shader_type spatial;
render_mode cull_disabled;
uniform sampler2D albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D rough : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform float strength=1.;
uniform vec3 scale=vec3(1.);
uniform float contrast=.6;
varying vec3 p;
varying vec3 orientation;

void vertex(){
	p=VERTEX;
	orientation=NORMAL;
}
void fragment(){
	vec3 n=abs(orientation);
	vec3 q=p*scale;
	vec2 uv=n.y>.68?q.xz:vec2(n.x>n.z?q.z:q.x,-q.y);
	vec3 rgb=texture(albedo,uv).rgb;
	vec3 bump=texture(normal_tex,uv).xyz*2.-1.;
	float luminance=dot(rgb, vec3(.245,.611,.144));
	vec3 pigment=mix(vec3(luminance),rgb,.065);
	ALBEDO = tint*(pigment*contrast+vec3(1.-contrast)*.109);
	float damp=1.-smoothstep(.38,.87,p.y+cos(p.x*5.4+p.z*3.57)*.059);
	ALBEDO *= 1.-damp*.263;
	vec3 dp1=dFdx(VERTEX),dp2=dFdy(VERTEX);
	vec2 duv1=dFdx(uv),duv2=dFdy(uv);
	vec3 edge1=cross(dp2,NORMAL),edge2=cross(NORMAL,dp1);
	vec3 T=edge1*duv1.x+edge2*duv2.x;
	vec3 B=edge1*duv1.y+edge2*duv2.y;
	float f=inversesqrt(max(1e-16,max(dot(T,T),dot(B,B))));
	NORMAL = normalize(NORMAL+strength*(T*bump.x-B*bump.y)*f);
	ROUGHNESS = clamp(texture(rough,uv).r*.85+.18,.43,.96);
}
