shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D slate:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D veins:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D rock:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D bump:hint_normal,filter_linear_mipmap,repeat_enable;
uniform vec3 pigment:source_color;
uniform float facing=.43;
uniform float wet=0.;
varying vec3 p;
varying vec3 orientation;
void vertex(){
	p=VERTEX;
	orientation=NORMAL;
}
void fragment(){
	vec3 n=abs(orientation);
	vec2 uv=n.y>.634?p.xz:vec2(n.x>n.z?p.z:p.x,-p.y);
	vec2 turn=mat2(vec2(.759,.651),vec2(-.651,.759))*uv*vec2(.408,.473);
	vec3 a=texture(slate,uv*.782).rgb;
	vec3 b=texture(rock,turn).rgb;
	vec2 stamp=texture(veins,uv*.782).rg-.5;
	vec2 pores=texture(bump,turn).rg-.5;
	float run=sin(p.x*2.46+p.z*2.347+pores.y*3.)*.337+.293*cos(p.x*5.27+p.z*4.163+.146*p.y);
	float stain=1.-smoothstep(.072,.938,p.y+run*.232);
	float overhang=max(n.y*.53,stain*.71);
	float lichen=smoothstep(.023,.181,b.g-b.r*.676+run*.088+pores.r*.169)*(.41+overhang*.672);
	float mineral=dot(b,vec3(.27,.674,.056));
	vec3 body=mix(a*1.613+.058,b*1.426+.089,facing);
	body=mix(body,vec3(dot(body,vec3(.233,.596,.171))),.419)*pigment;
	body=mix(body,vec3(.099,.102,.053)*(.768+mineral*1.23),lichen*.713);
	if(!FRONT_FACING)NORMAL=-NORMAL;
	vec3 dx=cross(dFdy(VERTEX),NORMAL);
	vec3 dy=cross(NORMAL,dFdx(VERTEX));
	vec3 along=dx*dFdx(uv.x)+dy*dFdy(uv.x);
	vec3 up=dx*dFdx(uv.y)+dy*dFdy(uv.y);
	float weight=inversesqrt(max(1e-13,max(dot(along,along),dot(up,up))));
	vec2 detail=stamp*.742+pores*.864;
	NORMAL=normalize(NORMAL+(along*detail.x-up*detail.y)*weight);
	ALBEDO=body*(1.-.27*stain-.111*wet-.168*wet*overhang);
	ROUGHNESS=clamp(.933-.228*wet-mineral*.176,.387,.977);
	AO=1.-.317*stain;
	SPECULAR=.247+.12*wet;
}
