shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D grain : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal,filter_linear_mipmap_anisotropic;
uniform float rain=0.;
uniform float night=0.;
uniform float concrete=0.;
varying vec3 wp;
varying vec3 norm;
float hash(vec2 i){
	vec3 h=fract(i.xyx*vec3(.1227,.1121,.1069));
	h+=dot(h,h.zxy+17.9);
	return fract((h.x+h.z)*h.y);
}
float noise2(vec2 p){
	vec2 q=floor(p),r=fract(p);r=r*r*(3.-2.*r);
	return mix(mix(hash(q),hash(q+vec2(1.,0.)),r.x),mix(hash(q+vec2(0.,1.)),hash(q+1.),r.x),r.y);
}
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	norm=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	TANGENT=normalize(vec3(1.,0.,.0)-NORMAL* NORMAL.x+vec3(0.,.001,.0));
	BINORMAL=cross(NORMAL,TANGENT);
}
void fragment(){
	vec2 p=wp.xz;
	vec2 coords=p*mix(.246,.176,concrete);
	vec3 base=texture(grain,coords).rgb;
	vec3 b=texture(bumps,coords).rgb;
	float n=noise2(p*.281)*.61+noise2(p*.837)*.29+noise2(p*4.12)*.1;
	float age=noise2(p*.0198+vec2(1.71,2.71));
	float rut=abs(fract((abs(wp.x-190.)<10.1&&wp.z<63.&&wp.z>-460.?wp.x+1.:wp.z+13.)*.23)-.5);
	float traffic=smoothstep(.137,.231,rut)*(1.-smoothstep(.23,.363,rut));
	float fine=1.-smoothstep(27.,125.,length(wp-CAMERA_POSITION_WORLD));
	float wetness=rain*.52+night*.096+rain*.49*smoothstep(.32,.766,n+.17*age);
	float puddle=smoothstep(.77,.949,wetness);
	vec3 col=base*mix(vec3(.78,.807,.88),vec3(1.14,1.11,1.07),concrete)*(1.02+n*.24)*(.87+age*.22);
	col*=1.-traffic*.146*(1.-concrete);
	col+=vec3(.022,.025,.028)*(.62+.38*n)*concrete;
	vec2 wave=vec2(.0);
	if(rain>.05){
		vec2 uv=p*1.917;
		float t=fract(hash(floor(uv))+TIME*1.22);
		vec2 offset=fract(uv)-.5;
		float ring=length(offset)-t*.397;
		wave=offset*exp(-abs(ring)*73.)*(1.-t)*.877;
	}
	float ripple=clamp(.18+wetness*.42,.0,.8);
	vec3 surf=vec3((b.xy-.5)*mix(.734,.071,puddle)+wave*rain*fine,.5);
	NORMAL_MAP=vec3(surf.xy+.5,1.);
	NORMAL_MAP_DEPTH=.94;
	ALBEDO=col*(1.-.431*wetness);
	ROUGHNESS=mix(.792-.039*traffic,.135,clamp(wetness,.0,1.));
	SPECULAR=mix(.226,.56,wetness);
	METALLIC=.146*wetness;
}
