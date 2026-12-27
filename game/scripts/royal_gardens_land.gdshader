shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Common grain, iron staining and water plane tie the boulder scans, island
// edges, mountain and worn blocks together. All geography is in metres.
uniform int domain=0;
uniform sampler2D humus:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D humus_n:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D shingles:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D shingles_n:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D clover:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D clover_n:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D stone:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D stone_n:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D ashlar:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D ashlar_n:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D seam:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D noise_field:filter_linear_mipmap,repeat_enable;
uniform float wet=0.;
uniform float season=0.;
varying vec3 pos;
varying vec3 facet;
varying vec4 layer;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	facet=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	layer=(domain==2||domain==4)?INSTANCE_CUSTOM:COLOR;
}

void fragment(){
	vec3 face=normalize(facet);
	vec2 site=pos.xz+pos.y*vec2(.432,-.638);
	float moraine=texture(noise_field,site*.046).b;
	float seam_noise=texture(noise_field,site*.276).b;
	float grit=texture(noise_field,site*1.79).b;
	float wetline=pos.y-.105+.026*(grit-.5)+.047*(seam_noise-.5);
	float damp=(1.-smoothstep(.007,.086+.089*seam_noise,wetline));
	float tide=1.-smoothstep(-.027,.024,wetline);
	float fleck=.193*moraine+.517*seam_noise+.29*grit;
	vec2 moss_uv=mat2(vec2(.6,.8),vec2(-.8,.6))*site*.48;
	vec3 moss=texture(clover,moss_uv).rgb;
	float sun=clamp(.51+.58*face.y,.17,1.);
	float weather=mix(.94,1.22,grit)*mix(.764,1.089,moraine);
	vec3 mineral;
	float rough=.839;
	vec3 bump=vec3(.0);
	float ao=1.;
	moss=mix(moss*vec3(.827,.982,.638),vec3(.932,.621,.297)*dot(moss,vec3(.34,.61,.05)),season*.768);
	if(domain==2){
		vec3 scan=texture(stone,UV).rgb;
		float pebble=dot(scan,vec3(.269,.601,.13));
		float softness=.068*layer.r+.106;
		mineral=mix(scan,vec3(1.11,1.,.883)*pebble,softness);
		float tuft=smoothstep(.519,.809,fleck+.148*face.y+.084*layer.b)*layer.g;
		mineral=mix(mineral,moss,tuft*.68);
		ao=clamp((.67+.524*layer.a)*(.867+sun*.159),.39,1.);
		vec3 micro=texture(stone_n,UV).rgb;
		micro=micro*2.-1.;
		NORMAL=normalize(NORMAL+.757*(TANGENT*micro.x+BINORMAL*micro.y));
		rough=.779;
	}else if(domain==4){
		vec3 chips=texture(shingles,site*.823).rgb;
		float y=dot(chips,vec3(.262,.643,.095));
		vec3 gneiss=vec3(1.061,.989,.863)*(.051+.584*y);
		float tuft=smoothstep(.457,.846,fleck+.117*face.y+.082*layer.b)*layer.g;
		mineral=mix(gneiss,moss,tuft*.73);
		bump=texture(shingles_n,site*.823).rgb*2.-1.;
		ao=clamp((.647+.521*layer.a)*(.853+sun*.162),.41,1.);
	}else if(domain==3){
		vec2 vein=UV*vec2(.37,.518);
		vec3 block=texture(ashlar,vein).rgb;
		float value=dot(block,vec3(.234,.648,.118));
		vec3 dye=mix(vec3(.622,.637,.594),vec3(.883,.769,.638),layer.r);
		mineral=dye*(value*.843+.087)*(.871+.28*grit);
		float age=smoothstep(.564,.763,fleck+.21*damp)*.86;
		mineral=mix(mineral,moss*.569,age);
		ao=layer.g;
		bump=texture(ashlar_n,vein).rgb*2.-1.;
		rough=.766;
	}else{
		vec2 uv=site*.307;
		vec3 soil=texture(humus,uv).rgb;
		float cover=smoothstep(.356,.682,fleck+.068*face.y);
		vec3 leaf=texture(clover_n,moss_uv).rgb*2.-1.;
		vec3 needles=texture(humus_n,uv).rgb*2.-1.;
		vec3 chips=texture(shingles,site*.689).rgb;
		vec3 gravel=texture(shingles_n,site*.689).rgb*2.-1.;
		if(domain==0){
			// Cliff faces use three projections; ledges collect leaf litter.
			vec3 w=abs(face);
			w=w*w*w*w;
			w/=max(.0001,w.x+w.y+w.z);
			vec3 rock=texture(seam,pos.zy*.167).rgb*w.x;
			rock+=texture(seam,pos.xz*.167).rgb*w.y;
			rock+=texture(seam,pos.xy*.167).rgb*w.z;
			float rift=sin(dot(pos,vec3(-1.243,9.758,.579))+3.74*seam_noise+1.83*grit);
			float cleft=smoothstep(.69,.989,rift);
			rock*=vec3(.936,.949,.916)*(.79+.34*moraine-.126*cleft);
			float ledge=smoothstep(.466,.872,face.y+.34*(fleck-.5));
			vec3 loam=mix(soil*.918,moss*.898,cover*.82);
			mineral=mix(rock,loam,ledge);
			bump=mix(gravel,mix(needles,leaf,cover),ledge);
			ao=.782+.184*face.y+.08*seam_noise;
		}else{
			float silt=1.-smoothstep(.022,.19,wetline+.145*(grit-.5));
			cover*=layer.r;
			mineral=mix(soil,moss,cover);
			mineral=mix(mineral,chips*vec3(.694,.715,.665),silt);
			bump=mix(mix(needles,leaf,cover),gravel,silt);
			ao=layer.g;
		}
	}
	if(domain!=2){
		vec3 t=normalize(cross(abs(face.y)>.847?vec3(0.,0.,1.):vec3(0.,1.,0.),face));
		vec3 b=cross(face,t);
		vec3 f=normalize(face+.557*(t*bump.x+b*bump.y));
		NORMAL=normalize(mat3(VIEW_MATRIX)*f);
		if(dot(NORMAL,VIEW)<0.)NORMAL=-NORMAL;
	}
	ALBEDO=mineral*weather*(1.-.347*damp-.15*wet)*(1.-.251*tide)*(.638+.362*ao);
	AO=clamp(ao,.135,1.);
	ROUGHNESS=clamp(rough-.465*damp-.273*wet,.128,.969);
	SPECULAR=.158+.222*damp+.116*wet;
}
