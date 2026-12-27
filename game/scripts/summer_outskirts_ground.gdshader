shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D contact: filter_linear_mipmap,repeat_disable;
uniform sampler2D cloud: filter_linear_mipmap,repeat_enable;
uniform sampler2D turf: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grass: source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D soil: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D litter: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D scuff: hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rock: source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D road: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D bumps: hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform bool path=false;
uniform float season=0.;
uniform float wet=0.;
varying vec3 site;
void vertex(){
	site=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float segment(vec2 p,vec2 a,vec2 b){
	vec2 v=p-a;
	vec2 u=b-a;
	return length(v-u*clamp(dot(v,u)/dot(u,u),0.,1.));
}
float outline(vec2 p){
	vec2 a=vec2(-.436,-.126);
	vec2 b=vec2(.436,-.126);
	vec2 c=vec2(-.064,-.126);
	vec2 saddle=vec2(-.182,.221);
	vec2 front=vec2(.226,.187);
	float d=min(abs(length(p-a)-.211),abs(length(p-b)-.211));
	d=min(d,segment(p,a,c));
	d=min(d,segment(p,c,front));
	d=min(d,segment(p,a,saddle));
	d=min(d,segment(p,c,vec2(-.202,.277)));
	d=min(d,segment(p,saddle,front));
	d=min(d,segment(p,b,vec2(.198,.316)));
	d=min(d,segment(p,vec2(.107,.316),vec2(.296,.316)));
	d=min(d,segment(p,vec2(-.284,.28),vec2(-.126,.28)));
	return d;
}
void fragment(){
	vec2 p=site.xz+vec2(1144.,-248.);
	vec2 q=vec2(.813*p.x+.582*p.y,.813*p.y-.582*p.x);
	float crown=texture(contact,p/vec2(746.,227.)).r;
	float drift=texture(cloud,p*.0131).b;
	float grit=texture(cloud,q*.738).b;
	float patches=texture(cloud,p*.119+q*.014).b;
	float mixfield=.496*patches+.324*drift+.18*grit;
	float shade=smoothstep(.06,1.,crown+(.186*grit-.089));
	float scuffing=smoothstep(.31,.773,mixfield+.229*shade);
	vec3 sand=texture(soil,q*.319+.051*grit).rgb;
	vec3 blades=texture(turf,p*.473).rgb;
	vec3 mown=texture(grass,p*.143+vec2(.147,.351)).rgb;
	vec3 fallen=texture(litter,q*.375+.064*patches).rgb;
	vec2 h=texture(scuff,q*.319).xy-.5;
	vec3 young=mix(vec3(.247,.419,.167),vec3(.383,.478,.223),drift);
	vec3 old=vec3(.659,.481,.213);
	vec3 duff=mix(blades,mown,.517)*mix(young,old,season*.81);
	float leaf=smoothstep(.243,.773,mixfield+.231*season-.061);
	vec3 earth=mix(duff,mix(sand*vec3(.491,.539,.391),fallen*.816,leaf),scuffing);
	earth*=.793+.221*grit+.23*drift;
	vec3 color=earth;
	float rough=.946;
	float shine=.126;
	if(path){
		float w=COLOR.r*4.;
		float cycle=COLOR.g;
		float meet=COLOR.b;
		vec2 tip=UV;
		float distance_m=length(VERTEX);
		float edge=abs(tip.x)-w+(grit-.5)*.095+(patches-.5)*.18;
		vec3 stone=texture(rock,p*.492).rgb;
		vec3 aggregate=texture(road,p*.384).rgb;
		vec2 bb=texture(bumps,p*.384).rg-.5;
		vec3 brick=mix(aggregate*vec3(1.133,.61,.423),sand*vec3(.833,.521,.367),.217+.312*grit);
		vec3 track=mix(sand*vec3(.981,.871,.762),stone*vec3(.772,.691,.543),.21+.227*patches);
		vec3 wearing=mix(track,brick,cycle);
		float tread=1.-smoothstep(.121,.318,abs(abs(tip.x)-.88));
		wearing*=.856+.157*grit+.093*patches+.068*tread;
		float margin=abs(tip.x)-w+.162+(grit-.5)*.011;
		float aa=clamp(fwidth(tip.x),.003,.09);
		float rim=smoothstep(-aa,aa,margin)*(1.-meet)*cycle;
		float gap=abs(fract(tip.y*1.642+.12)-.5);
		float bevel=1.-smoothstep(.004,.015+aa,gap);
		vec3 kerb=stone*(.597+.117*grit+.153*drift-.23*bevel);
		wearing=mix(wearing,kerb,rim);
		float dash=(1.-smoothstep(.023-aa,.023+aa,abs(tip.x)))*step(.579,fract(tip.y*.215));
		float stripe=1.-smoothstep(.019-aa,.019+aa,abs(margin+.13));
		float paint=max(dash,stripe);
		vec2 stamp=vec2(mod(tip.y+8.5,54.)-27.,tip.x-.912);
		if(distance_m<52. && abs(stamp.x)<1. && abs(stamp.y)<.619){
			float bicycle=outline(stamp);
			paint=max(paint,1.-smoothstep(.017-aa,.017+aa,bicycle));
		}
		paint*=cycle*(1.-meet)*(1.-smoothstep(.023,.072,aa))*(.542+.342*grit);
		wearing=mix(wearing,vec3(.617,.581,.466),paint);
		float spill=smoothstep(-.788,.036,edge+patches*.209);
		float debris=smoothstep(.431,.827,grit*.36+patches*.45+.216*shade);
		wearing=mix(wearing,fallen*1.16,spill*debris*(.52+.354*season));
		float soft=smoothstep(mix(-.31,-.069,cycle),.24,edge);
		color=mix(wearing,earth,soft);
		h=mix(mix(h,bb,cycle*.927),h,soft);
		float puddle=smoothstep(.59,.74,mixfield+.06*(1.-tread))*wet;
		rough=mix(.836,.29,wet*.571+puddle*.421);
		shine=.219+.198*puddle;
		color*=1.-.219*wet-.213*puddle;
	}else{
		vec2 border=min(p,vec2(746.,227.)-p);
		if(min(border.x,border.y)<.67+6.27*patches)discard;
		color*=1.-.206*wet;
		rough-=.249*wet;
	}
	color*=mix(vec3(1.),vec3(.423,.492,.537),shade);
	ALBEDO=color;
	AO=clamp(1.-.286*shade-.178*scuffing,.449,1.);
	SPECULAR=shine;
	ROUGHNESS=rough;
	NORMAL=normalize(mat3(VIEW_MATRIX)*vec3(.759*h.x,1.,-.759*h.y));
}
