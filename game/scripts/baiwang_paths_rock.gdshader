shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D rock_Diffuse: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rock_nor_gl: hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D leafy_grass_Diffuse: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D leafy_grass_nor_gl: hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D slate_Diffuse: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D slate_nor_gl: hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform float season=.0;
uniform float wet=.0;
varying vec3 site;
varying vec3 plane;
void vertex(){
	site=VERTEX+vec3(1550.,0.,95.);
	plane=NORMAL;
}
float noise_hash(vec2 p){
	vec3 a=fract(p.xyx*vec3(.1031,.103,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float fb(vec2 p){
	vec2 i=floor(p);
	vec2 u=fract(p);u=u*u*(3.-2.*u);
	return mix(mix(noise_hash(i),noise_hash(i+vec2(1.,0.)),u.x),
		mix(noise_hash(i+vec2(0.,1.)),noise_hash(i+vec2(1.,1.)),u.x),u.y);
}
void fragment(){
	vec3 n=normalize(plane);
	vec3 w=n*n;w*=w;
	w/=max(.001,w.x+w.y+w.z);
	vec2 p=site.xz+site.y*vec2(.713,-.368);
	vec2 wall=vec2(dot(site.xz,vec2(-.631,.777)),site.y);
	float r=fb(p*.781);
	float t=fb(p*2.697);
	float f=fb(p*14.33);
	float v=.372*r+.339*t+.289*f;
	float mason=COLOR.a;
	vec3 sample_m=site*mix(.331,.642,mason)+COLOR.r*vec3(.771,.622,.553);
	vec3 x=texture(rock_Diffuse,sample_m.zy).rgb;
	vec3 y=texture(rock_Diffuse,sample_m.xz).rgb;
	vec3 z=texture(rock_Diffuse,sample_m.xy).rgb;
	vec3 mx=texture(rock_nor_gl,sample_m.zy).rgb*2.-1.;
	vec3 my=texture(rock_nor_gl,sample_m.xz).rgb*2.-1.;
	vec3 mz=texture(rock_nor_gl,sample_m.xy).rgb*2.-1.;
	vec3 stone=x*w.x+y*w.y+z*w.z;
	vec3 bump=vec3(0.,mx.y,mx.x)*w.x+vec3(my.x,0.,my.y)*w.y+vec3(mz.x,mz.y,0.)*w.z;
	vec2 shale_uv=wall*.54+vec2(.204*site.z,.119*site.x);
	vec3 shale=texture(slate_Diffuse,shale_uv).rgb;
	vec2 flake=texture(slate_nor_gl,shale_uv).xy*2.-1.;
	float value=dot(shale,vec3(.289,.599,.112));
	float quartz=dot(stone,vec3(.289,.599,.112));
	float grit=smoothstep(.17,.62,quartz+t*.25);
	float bedding=dot(site,vec3(.165,1.034,-.071))+.071*(r-.5)+.035*(t-.5)+.013*(f-.5);
	float lens=.62*sin(bedding*19.25)+.37*sin(bedding*27.817+2.631*r)+.13*sin(bedding*72.27);
	float fracture=smoothstep(.689,.901,lens);
	float edge=smoothstep(.733,.926,-lens);
	float exposure=(1.-mason*.621)*(1.-smoothstep(.025,.113,fwidth(bedding)));
	float fissure=smoothstep(.739,.92,fb(wall*vec2(6.8,.589)+vec2(.27*v+.2*site.y,0.)));
	float oxidation=smoothstep(.381,.764,v*.583+COLOR.r*.23+grit*.2);
	vec3 tint=mix(vec3(.726,.747,.753),vec3(.881,.721,.573),oxidation);
	vec3 mineral=mix(stone*1.04,vec3(quartz*.394+value*.672),.247+.406*mason)*tint;
	mineral*=1.+exposure*(-.27*fracture+.187*edge-.234*fissure);
	mineral*=mix(.699,1.113,COLOR.r)*(.833+.299*t);
	vec2 loam_uv=p*.653;
	vec3 moss=texture(leafy_grass_Diffuse,loam_uv).rgb;
	vec2 fibre=texture(leafy_grass_nor_gl,loam_uv).xy*2.-1.;
	moss*=mix(vec3(.381,.529,.257),vec3(.697,.527,.262),season*.581);
	float shelf=smoothstep(.357,.941,n.y+.343*(r-.5));
	float colonized=v+.201*COLOR.b+.16*shelf+.069*(1.-COLOR.g);
	float grass=smoothstep(.59,.966,colonized)*(.36+.627*shelf)*(1.-.46*mason);
	float lichen=smoothstep(.654,.829,v+f*.14)*smoothstep(.87,.917,colonized+grit*.14);
	mineral=mix(mineral,moss,grass);
	mineral=mix(mineral,vec3(.338,.329,.196)*(.613+.416*grit),lichen*.461);
	vec3 tangent=normalize(cross(abs(n.y)>.897?vec3(0.,0.,1.):vec3(0.,1.,0.),n));
	vec3 across=cross(n,tangent);
	bump+=.349*(tangent*flake.x+across*flake.y)+vec3(0.,(fracture-edge)*.212*exposure,0.);
	bump=mix(bump,tangent*fibre.x+across*fibre.y,grass);
	vec3 surface=normalize(n+.649*(bump-n*dot(bump,n)));
	NORMAL=normalize(mat3(VIEW_MATRIX)*surface);
	if(dot(NORMAL,VIEW)<0.)NORMAL=-NORMAL;
	float cavities=COLOR.g*(.871+.13*grit)*(1.-.169*fracture);
	float rain=wet*(.582+.26*shelf+.153*r);
	ALBEDO=mineral*(.637+.379*cavities)*(1.-.293*rain);
	AO=clamp(cavities,.176,1.);
	ROUGHNESS=.815-.315*rain+.063*grass;
	SPECULAR=.204+.176*rain;
}
