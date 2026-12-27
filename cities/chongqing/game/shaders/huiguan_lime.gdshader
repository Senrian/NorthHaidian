shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D plaster : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bump : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stains : source_color, filter_linear_mipmap, repeat_enable;
uniform float night=0.;
uniform float wet=0.;
varying vec3 place;
void vertex() {
	place=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment() {
	vec2 uv=UV*vec2(.28,-.28);
	vec3 grain=texture(plaster,uv).rgb;
	float grime=texture(stains,uv*vec2(.48,.19)).r;
	float streak=texture(stains,uv*vec2(2.6,.22)).r;
	float mark=smoothstep(.06,.3,grime)*.24+smoothstep(.11,.36,streak)*.13;
	float moss=1.-smoothstep(.8,1.69+1.44*streak,UV.y);
	vec3 lime=COLOR.rgb*(.56+grain*.96)*(1.-mark);
	lime=mix(lime,vec3(.133,.109,.062),moss*.51);
	lime*=1.-.17*wet;
	vec2 normal=texture(bump,uv).rg*2.-1.;
	vec2 a=dFdx(UV),b=dFdy(UV);
	vec3 tangent=dFdx(VERTEX)*b.y-dFdy(VERTEX)*a.y;
	vec3 bitangent=dFdy(VERTEX)*a.x-dFdx(VERTEX)*b.x;
	NORMAL=normalize(NORMAL+normalize(tangent)*normal.x*.66+normalize(bitangent)*normal.y*.66);
	float glow=pow(.5+.5*cos(dot(place.xz,vec2(1.071,.953))),3.);
	float lamp=glow*exp(-.117*pow(abs(UV.y-2.),2.));
	ALBEDO=lime;
	ROUGHNESS=.89-wet*.18;
	EMISSION=lime*vec3(1.,.76,.44)*(.31+lamp*.87+.16*smoothstep(4.,9.,UV.y))*night;
}
