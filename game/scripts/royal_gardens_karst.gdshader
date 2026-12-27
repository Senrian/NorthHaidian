shader_type spatial;
render_mode cull_disabled,diffuse_burley;
uniform sampler2D chips:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D detail:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grain:filter_linear_mipmap,repeat_enable;
uniform sampler2D moss:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform float wet=0.;
uniform float season=0.;
varying vec3 site;
varying vec3 norm;
varying float shade;
varying float age;
void vertex(){
	site=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	norm=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	shade=COLOR.g;
	age=INSTANCE_CUSTOM.a;
}
void fragment(){
	vec3 n=normalize(norm);
	vec3 w=n*n;
	w*=w;
	w/=max(.0001,w.x+w.y+w.z);
	vec3 p=site*1.193;
	vec2 uv=site.xz+site.y*vec2(-.431,.576);
	float clouds=texture(grain,uv*.427).b;
	float grit=texture(grain,uv*2.716).b;
	vec3 cut=texture(chips,p.zx).rgb*w.y+texture(chips,p.xy).rgb*w.z+texture(chips,p.zy).rgb*w.x;
	float salt=sin(dot(site,vec3(-4.197,27.319,3.313))+clouds*7.386+grit*1.69);
	float line=smoothstep(.939,.99,salt);
	float calcite=texture(grain,site.xy*vec2(1.97,.213)+clouds*.117).b;
	float luma=dot(cut,vec3(.298,.562,.14));
	vec3 stone=mix(vec3(.84,.838,.762),vec3(.698,.766,.754),age)*(.369*luma+.173+.063*calcite);
	float stain=smoothstep(.312,.678,.53*clouds+.34*grit+.13*calcite);
	float water=(1.-smoothstep(.025,.516,site.y-.105+.231*(grit-.5)+.186*(clouds-.5)));
	stone*=(.634+.297*grit+.117*line)*(.729+.177*age+.296*stain);
	float green=smoothstep(.476,.839,clouds*.72+grit*.263+.168*n.y+.296*(1.-shade)+.119*water);
	vec3 cover=texture(moss,uv*.718).rgb*vec3(.822,.796-.224*season,.529);
	vec3 pigment=mix(stone,cover,green*.836);
	ALBEDO=pigment*(.441+.577*shade)*(.92+.11*n.y)*(1.-.42*water-.211*wet);
	AO=shade;
	vec3 bump=texture(detail,uv*1.17).rgb*2.-1.;
	vec3 t=normalize(cross(n,abs(n.y)>.871?vec3(0.,0.,1.):vec3(0.,1.,0.)));
	NORMAL=normalize(mat3(VIEW_MATRIX)*(n+(t*bump.x+cross(t,n)*bump.y)*.343));
	if(dot(NORMAL,VIEW)<0.)NORMAL=-NORMAL;
	ROUGHNESS=.841-wet*.336-water*.216;
	SPECULAR=.218+.193*wet;
}
