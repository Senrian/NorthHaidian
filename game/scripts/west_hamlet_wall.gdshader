shader_type spatial;
render_mode cull_disabled,diffuse_burley;
uniform sampler2D albedo:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex:hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D rough:repeat_enable,filter_linear_mipmap;
uniform sampler2D plaster:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D lime_n:hint_normal,repeat_enable,filter_linear_mipmap;
uniform float wet=0.;
uniform float exposed=0.;
varying vec3 pt;
varying vec3 wn;
void vertex(){
	pt=VERTEX;
	wn=NORMAL;
}
void fragment(){
	// Keep courses horizontal on gables and on the returns of the garden walls.
	vec3 n=abs(wn);
	vec2 p=n.y>.71 ? pt.xz : vec2(n.x>n.z ? pt.z : pt.x,-pt.y);
	vec2 uv=p*vec2(.976,1.119);
	vec3 clay=texture(albedo,uv).rgb;
	float salt=texture(rough,p*vec2(.251,.671)).r;
	vec2 flake=texture(lime_n,p*.327).rg-.5;
	float breakline=.073*sin(p.x*1.93+salt*1.62)+.061*sin(p.x*4.21+flake.g*15.)+.11*flake.r;
	float wicking=1.-smoothstep(.065,.54,pt.y+breakline);
	float age=1.-smoothstep(.54+breakline,.588+breakline,pt.y+.32*flake.g);
	float lime=(1.-age)*(1.-exposed);
	float stone=dot(clay,vec3(.28,.6,.12));
	vec3 face=vec3(.058,.058,.055)+vec3(.31,.329,.37)*stone;
	face=mix(face,vec3(.185,.17,.142),.44*smoothstep(.098,.297,stone));
	vec3 field=texture(plaster,vec2(.47,.471)*p).rgb;
	vec3 wash=field*vec3(.842,.773,.656)*(.87+.16*salt+.062*sin(p.x*.406));
	vec3 colour=mix(face,wash,lime);
	colour=mix(colour,vec3(.066,.08,.039),wicking*smoothstep(.558,.888,salt+2.*flake.x)*.538);
	float cap=smoothstep(2.48,3.55,pt.y);
	float shade=.821+.179*(1.-cap);
	vec2 bump=mix(texture(normal_tex,uv).rg-.5,flake*.51,lime);
	vec3 grain=cross(dFdy(VERTEX),NORMAL);
	vec3 wind=cross(NORMAL,dFdx(VERTEX));
	vec3 along=grain*dFdx(p.x)+wind*dFdy(p.x);
	vec3 up=grain*dFdx(p.y)+wind*dFdy(p.y);
	float ortho=inversesqrt(max(1e-14,max(dot(along,along),dot(up,up))));
	NORMAL=normalize(NORMAL+(along*bump.x-up*bump.y)*ortho*1.12);
	ALBEDO=colour*shade*(1.-.32*wicking)*(1.-wet*(.12+.18*wicking));
	ROUGHNESS=clamp(.746+.162*salt-.24*wet,.449,.97);
	AO=clamp(shade-.269*wicking,.42,1.);
	SPECULAR=.238+.156*wet;
}
