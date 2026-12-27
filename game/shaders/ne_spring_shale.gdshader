shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D slate:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D slate_norm:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D forest:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D current_map:filter_linear_mipmap,repeat_enable;
uniform float rain=0.;
uniform float autumn=0.;
varying vec3 local;
varying vec3 face;
void vertex(){
	local=VERTEX;
	face=NORMAL;
}
void fragment(){
	vec3 normal=normalize(face);
	vec3 w=pow(abs(normal),vec3(4.));
	w/=max(.001,dot(w,vec3(1.)));
	vec2 q=local.zy+local.x*vec2(.39,-.26);
	float fold=texture(current_map,q*.068).b;
	float grains=texture(current_map,q*.691).a;
	vec3 p=local*vec3(.236,.313,.228);
	p.y+=p.z*.17-p.x*.059+.168*fold;
	vec3 rock=texture(slate,p.zy).rgb*w.x+texture(slate,p.xz).rgb*w.y+texture(slate,p.xy).rgb*w.z;
	vec2 a=texture(slate_norm,p.zy).rg-.5;
	vec2 b=texture(slate_norm,p.xz).rg-.5;
	vec2 c=texture(slate_norm,p.xy).rg-.5;
	vec3 bump=w.x*vec3(0.,a.y,a.x)+w.y*vec3(b.x,0.,b.y)+w.z*vec3(c,0.);
	float cut=local.y+.134*local.z-.038*local.x+.371*fold+.131*grains;
	float band=.76+.39*fold+.199*grains+.085*sin(cut*3.41)-.39*pow(max(.0,sin(cut*4.47)),17.);
	float vein=smoothstep(.956,.996,sin(cut*8.52+.11*sin(cut)));
	vec3 ore=rock*vec3(.739,.832,.831)*(band+.21*vein);
	float run=(1.-smoothstep(1.45,5.23,abs(local.z+.94+.73*fold)))*(1.-smoothstep(12.34,14.36,local.y));
	float low=1.-smoothstep(-.13,.41,local.y+.15*(grains-.42));
	float damp=clamp(.85*run+.64*rain+low,0.,1.);
	float moss=smoothstep(.49,.99,.49*max(.0,normal.y)+.51*fold+.41*grains+.24*damp-.34*low);
	vec3 plant=texture(forest,q*.31+fold*.074).rgb*mix(vec3(.247,.407,.16),vec3(.372,.301,.096),autumn*.74);
	ALBEDO=mix(ore,plant*(.64+.87*grains),moss*.89)*(1.-.47*damp);
	NORMAL=normalize(mat3(VIEW_MATRIX)*normalize(normal+1.13*(bump-normal*dot(normal,bump))));
	ROUGHNESS=.826-.48*damp+.12*moss;
	SPECULAR=.22+.27*damp-.18*moss;
	AO=.624+.23*fold+.153*grains;
}
