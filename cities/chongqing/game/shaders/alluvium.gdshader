shader_type spatial;
render_mode cull_disabled,diffuse_burley;
uniform sampler2D scree : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D mud : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D strata : source_color,filter_linear_mipmap_anisotropic;
uniform float damp=.0;
uniform float edge=1.;
varying vec3 position;
varying vec3 surface;
varying vec4 tint;
void vertex(){
	position=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	surface=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	tint=COLOR;
}
void fragment(){
	vec3 at=position;
	vec3 w=pow(abs(normalize(surface)),vec3(3.));
	w/=max(.001,w.x+w.y+w.z);
	vec3 rock=w.x*texture(strata,at.zy*.19).rgb+w.z*texture(strata,at.xy*.19).rgb+w.y*texture(strata,at.xz*.22).rgb;
	vec3 soil=texture(mud,at.xz*.161).rgb;
	vec3 gravel=texture(scree,at.xz*.247).rgb;
	float outcrop=clamp(1.25-w.y+.58*cos(dot(at.xz,vec2(.14,.37))),0.,1.);
	vec3 dry=mix(mix(gravel*1.35,soil*1.5,smoothstep(1.3,6.21,at.y)),rock*1.48,outcrop);
	float wet_edge=smoothstep(.0,.23,at.y+.07*sin(at.z*4.21+at.x*.45+TIME)+.041*cos(at.x*3.62+TIME*2.2));
	float waterline=1.-wet_edge;
	vec3 stone=mix(rock*1.51,dry,edge);
	float moss=smoothstep(.66,1.03,soil.g*4.+.2*cos(at.z*.19+at.x*.14));
	vec3 grain=tint.rgb*mix(vec3(1.),vec3(.56,.8,.51),moss*.67);
	ALBEDO=stone*grain*(1.-.26*damp)*(.98-.56*waterline);
	ROUGHNESS=mix(.887,.29,max(damp*.57,waterline));
	SPECULAR=.24+.27*waterline;
}
