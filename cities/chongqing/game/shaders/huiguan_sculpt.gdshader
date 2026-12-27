shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D weather : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grain : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float night=0.;
uniform float wet=0.;
varying vec3 place;
varying vec3 outward;
void vertex(){
	place=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	outward=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec3 w=pow(abs(outward),vec3(3.));
	w/=max(.0001,w.x+w.y+w.z);
	vec3 uv=place*1.71;
	vec3 a=texture(weather,uv.zy).rgb*w.x+texture(weather,uv.xz).rgb*w.y+texture(weather,uv.xy).rgb*w.z;
	vec3 n=(texture(grain,uv.zy).rgb-.5)*w.x+(texture(grain,uv.xz).rgb-.5)*w.y+(texture(grain,uv.xy).rgb-.5)*w.z;
	float l=dot(a,vec3(.28,.53,.19));
	float metal=smoothstep(.55,.81,COLOR.a);
	float edge=.82+.18*outward.y+.077*outward.z;
	vec3 tint=COLOR.rgb*(.61+2.67*l)*edge;
	ALBEDO=tint*(1.-.16*wet);
	METALLIC=metal*.57;
	ROUGHNESS=.79-.412*metal-.212*wet;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(n.r,n.g,n.b-.5)*mix(.55,.29,metal));
	EMISSION=tint*vec3(.97,.639,.291)*(.049+.579*night)*(1.+metal);
}
