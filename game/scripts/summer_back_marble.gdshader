shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D chalk: source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stain: source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool hull=false;
varying vec3 place;
varying vec3 orient;
void vertex(){
	place=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	orient=MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment(){
	vec2 uv=abs(orient.z)>.573?place.xy:place.zy;
	if (abs(orient.y)>.81) uv=place.xz;
	vec3 rock=texture(chalk,uv*.429).rgb;
	float drift=texture(stain,uv*.216+place.zx*.093).r;
	float grain=texture(stain,uv*2.14).r;
	float line=abs(sin((uv.x+.427*uv.y)*3.142+drift*6.7+.43*rock.g+.163*grain));
	float vein=(1.-smoothstep(.011,.131,line))*(.16+.39*drift);
	vec3 tint=mix(vec3(.745,.697,.602),vec3(.609,.622,.584),clamp(.613*drift+grain*.262,.0,1.));
	ALBEDO=tint*(.661+.478*rock+.124*grain+.24*drift-vein*.718);
	if (hull) {
		vec2 bond=vec2(uv.x*.665,place.y*2.556);
		bond.x+=.5*mod(floor(bond.y),2.);
		vec2 d=abs(fract(bond)-vec2(.5));
		float joint=smoothstep(.481,.493,max(d.x,d.y));
		float tide=1.-smoothstep(.211,.696,place.y+.467*(grain-.5));
		ALBEDO=mix(ALBEDO*.779,vec3(.107,.113,.079),.231*joint+.743*tide);
	}
	ROUGHNESS=(hull?.82:.517)+.187*(grain-.354);
	SPECULAR=hull?.218:.313;
}
