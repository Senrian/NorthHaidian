shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Across mouldings, flutes and the leaded dome, stains run vertically while
// porous chips sit on the local surface. Values below are linear albedos.
uniform sampler2D marble: source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D mineral: source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D inclusions:hint_normal,repeat_enable,filter_linear_mipmap;
uniform vec3 chalk=vec3(.65,.624,.552);
uniform float age=.4;
varying vec3 site;
varying vec3 norm;

void vertex(){
	site=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	norm=MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment(){
	vec3 n=normalize(norm);
	vec3 pos=site+vec3(426.,.0,63.);
	vec3 weights=pow(abs(n),vec3(3.));
	weights/=max(.0001,dot(weights,vec3(1.)));
	vec3 t=pos*vec3(.691,.741,.746);
	float stone=texture(marble,t.zy).g*weights.x+texture(marble,t.xz).g*weights.y+texture(marble,t.xy).g*weights.z;
	vec2 uv=vec2(pos.x-.847*pos.z,pos.y+.076*pos.x);
	float iron=texture(mineral,uv*vec2(.286,.126)).g;
	float rind=texture(mineral,t.zx*.293+vec2(.193,.263)+pos.y*.144).r;
	vec3 spots=vec3(.0);
	spots.zy+=(texture(inclusions,t.zy*2.119).rg-vec2(.5))*weights.x;
	spots.xz+=(texture(inclusions,t.xz*2.119).rg-vec2(.5))*weights.y;
	spots.xy+=(texture(inclusions,t.xy*2.119).rg-vec2(.5))*weights.z;
	float pores=min(.862,length(spots));
	float heel=1.-smoothstep(.034,.633,pos.y-.164*iron);
	float trace=abs(sin(uv.x*2.141+uv.y*3.54+rind*4.38+stone*1.636+.197*pores));
	float vein=1.-smoothstep(.009,.106,trace);
	float rain=smoothstep(.173,.466,iron+.271*rind);
	vec3 worn=chalk*(.762+.273*stone+.239*iron+.163*rind-.311*pores-.084*vein);
	float runoff=age*(.264*rain+.139*pores+.436*heel+.121*step(.664,n.y));
	vec3 patina=mix(vec3(.212,.157,.089),vec3(.071,.092,.043),clamp(heel+rain*.529,.0,1.));
	ALBEDO=mix(worn,patina,clamp(runoff,.0,.641));
	NORMAL=normalize(mat3(VIEW_MATRIX)*(n+spots*(.227+.203*age)));
	ROUGHNESS=.588+.163*age+.141*pores;
	SPECULAR=.248;
}
