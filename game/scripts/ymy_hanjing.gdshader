shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grain_n : hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grit : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grit_n : hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D loam : repeat_enable,filter_linear_mipmap_anisotropic;
uniform float wet=.0;
uniform float autumn=.0;
varying vec3 site;
varying vec3 outcrop;
void vertex(){
	site=VERTEX;
	outcrop=NORMAL;
}
vec3 mineral(sampler2D tex,vec3 p,vec3 w){
	return texture(tex,p.zy).rgb*w.x+texture(tex,p.xz).rgb*w.y+texture(tex,p.xy).rgb*w.z;
}
vec3 chips(sampler2D tex,vec3 p,vec3 w){
	vec2 a=texture(tex,p.zy).rg-.5;
	vec2 b=texture(tex,p.xz).rg-.5;
	vec2 c=texture(tex,p.xy).rg-.5;
	return vec3(.0,a.y,a.x)*w.x+vec3(b.x,.0,b.y)*w.y+vec3(c,.0)*w.z;
}
float hash(vec2 i){
	vec3 p=fract(i.xyx*vec3(.1071,.1276,.119));
	p+=dot(p,p.zyx+31.47);
	return fract((p.x+p.y)*p.z);
}
// Pairs of adjacent square units, alternately turned in the diagonal
// bond on the raised halls. Return the brick, the joint and the bevel.
vec3 bond(vec2 q,bool diagonal,float chip){
	vec2 p=diagonal?mat2(vec2(.7071,.7071),vec2(-.7071,.7071))*q/.213:q/.312;
	float aa=.46*max(length(dFdx(p)),length(dFdy(p)));
	vec2 u;
	vec2 id;
	if(diagonal){
		vec2 cell=floor(p);
		float lane=mod(cell.x-cell.y,4.);
		vec2 offset=lane<1.5?vec2(lane,0.):vec2(0.,3.-lane);
		id=cell-offset;
		u=(fract(p)+offset)*(lane<1.5?vec2(.5,1.):vec2(1.,.5));
	}else{
		p.x+=mod(floor(p.y),2.);
		p.x*=.5;
		id=floor(p);
		u=fract(p);
	}
	float tile=hash(id);
	vec2 dist=abs(.5-u);
	float edge=.5-max(dist.x,dist.y);
	float gap=1.-smoothstep(.001,.013+.014*chip+aa,edge);
	float lip=1.-smoothstep(.004,.041+aa,abs(edge-.031));
	float detail=1.-smoothstep(.061,.381,aa);
	return vec3(mix(.5,tile,detail),gap*detail,lip*detail);
}

float embroidery(vec3 p){
	float x=abs(p.x);
	vec2 q=x<20.44?vec2(x-16.94,p.z-12.041):vec2(x-24.14,p.z-12.219);
	float phi=atan(q.y,q.x+.0001);
	float y=p.y-.106+.006*sin(7.*phi)+.006*cos(36.*phi);
	float aa=max(.004,fwidth(y));
	float stripe=1.-smoothstep(.016,.021+aa,abs(y-2.196));
	// Mirrored cloud curls woven into the crown.
	vec2 uv=vec2(abs(fract(1.90986*phi)-.5)*2.,(2.865-y)*2.64);
	float brim=1.-smoothstep(.219,.246,uv.y);
	float x0=uv.x-.503;
	float curl=length(vec2(x0,(uv.y-.587)*1.09));
	float stroke=1.-smoothstep(.074,.101,abs(curl-.266));
	stroke*=smoothstep(-.12,.069,-x0+.32-uv.y*.51);
	float wing=max(.0,1.-smoothstep(.05,.21,abs(uv.x-.771+.274*uv.y)));
	wing*=1.-smoothstep(.57,.817,uv.y);
	float dot0=1.-smoothstep(.073,.118,length(uv-vec2(.471,.511)));
	return max(stripe,max(brim,max(max(stroke,wing),dot0)));
}
void fragment(){
	vec3 p=site;
	vec3 n=normalize(outcrop);
	vec3 w=pow(abs(n),vec3(4.));
	w/=max(.0001,w.x+w.y+w.z);
	int kind=int(UV2.x+.5);
	float cavity=clamp(UV2.y,.216,1.);
	float base=clamp(UV.x,.174,1.21);
	float age=clamp(UV.y,.0,1.);
	float near=1.-smoothstep(33.,73.,length(VERTEX));
	vec3 chalk=mineral(grain,p*.698,w);
	vec3 gravel=mineral(grit,p*1.413+vec3(.189,.318,.298),w);
	vec3 earth=mineral(loam,p*.332+vec3(1.334,.837,.114),w);
	float pores=dot(gravel,vec3(.29,.59,.12));
	float grain0=dot(chalk,vec3(.31,.501,.189));
	float stains=dot(earth,vec3(.267,.593,.14));
	float wet_edge=1.-smoothstep(.114,.782,p.y);
	float rough=.818;
	float bump=.441;
	float crust=clamp(.338*age+1.08*(.482-stains)+.42*(1.-cavity),.0,1.);
	vec3 albedo=mix(vec3(.711,.694,.625),vec3(.396,.348,.284),crust);
	if(kind==1){
		albedo=mix(vec3(.352,.357,.346),vec3(.261,.231,.193),crust);
	}else if(kind==2){
		albedo=vec3(.25,.181,.105)*earth*(.817+.888*pores);
		bump=1.311;
	}else if(kind==3){
		albedo=mix(vec3(.256,.269,.282),vec3(.337,.268,.198),crust);
		albedo*=.851+.431*pores;
		bump=.674;
	}else if(kind==4 || kind==5){
		vec3 paving=bond(p.xz,kind==4,pores);
		albedo=kind==4?vec3(.258,.268,.277):vec3(.339,.323,.294);
		albedo*=.732+.469*paving.x-.56*paving.y+.136*paving.z;
		albedo=mix(albedo,vec3(.296,.231,.179),crust*.242);
		bump=.207;
	}else if(kind==6){
		albedo=mix(vec3(.55,.277,.077),vec3(.883,.601,.316),pores);
		bump=.187;
	}else if(kind==7){
		albedo=vec3(.152,.037,.022);
		bump=.071;
		rough=.487;
	}else if(kind==8){
		albedo=mix(vec3(.247,.138,.067),vec3(.053,.096,.072),smoothstep(.294,.821,crust));
		rough=.526;
		METALLIC=.61;
		bump=.224;
	}else if(kind==9 || kind==10){
		float blue=kind==10?1.:(p.y>2.019?embroidery(p):.0);
		albedo=mix(vec3(.855,.812,.721),vec3(.014,.102,.24),blue);
		albedo*=.986+.022*sin(p.y*233.+grain0*6.7);
		bump=.078;
	}else if(kind==11){
		albedo=vec3(.736,.464,.151);
		METALLIC=.54;
		rough=.392;
		bump=.096;
	}else if(kind==12){
		albedo=vec3(.119,.056,.019);
		bump=.211;
	}else if(kind==13){
		albedo=vec3(.818,.677,.432);
		bump=.057;
	}else if(kind==14){
		float line=sin(26.*p.y+4.811*p.x+4.871*p.z+8.821*grain0);
		float fissure=smoothstep(.817,1.,line)*smoothstep(.322,.613,pores);
		albedo=mix(vec3(.679,.589,.429),vec3(.429,.394,.313),crust);
		albedo*=.853+.348*pores-.231*fissure;
		bump=1.415;
	}
	float joint=kind<6 || kind==14 ? 1. : .0;
	float moss=smoothstep(.293,.65,(.438-stains)+wet_edge*.11+(1.-cavity)*.57);
	albedo=mix(albedo,vec3(.084,.103,.039),moss*joint*(.643-.136*autumn));
	float wear=clamp((grain0-.461)*1.98+(pores-.453)*.842,-.51,.378);
	albedo*=1.+wear*mix(.297,.922,joint);
	albedo*=base*mix(.44,1.,cavity);
	vec3 perturb=chips(grain_n,p*.698,w)*.476+
		chips(grit_n,p*1.413+vec3(.189,.318,.298),w)*.487;
	NORMAL=normalize(mat3(VIEW_MATRIX)*(n+perturb*bump*(.218+.782*near)));
	ALBEDO=clamp(albedo*(1.-wet*.221),vec3(.001),vec3(.956));
	ROUGHNESS=clamp(rough-wet*.262,.213,.971);
	SPECULAR=.248+.19*wet;
	AO=clamp(cavity,.34,1.);
	AO_LIGHT_AFFECT=.258;
}
