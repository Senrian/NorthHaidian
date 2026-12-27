shader_type spatial;
#include "res://shaders/autumn.gdshaderinc"
render_mode diffuse_burley, specular_schlick_ggx;

// The original mountain material is kept over the adjoining forest. The two
// rows encode positions and directions at 0.5 m spacing along each route.
uniform sampler2D path_frame:filter_linear,repeat_disable;
uniform float season=0.;
uniform float damp=0.;
uniform sampler2D canopy : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D leaf_Diffuse : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leaf_nor_gl : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_Diffuse : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_nor_gl : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_Diffuse : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_nor_gl : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D concrete_Diffuse : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D concrete_nor_gl : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slate_Diffuse : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slate_nor_gl : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leafy_grass_Diffuse : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leafy_grass_nor_gl : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 position_m;
varying vec3 ground_normal;

void vertex(){
	position_m = VERTEX + vec3(1550.,0.,95.);
	ground_normal = NORMAL;
}

// The texture samples are geographic. Overlapping rotated scales keep variations
// in mineral grain and leaf cover independent of bends in the trails.
float hash_2(vec2 p) {
	vec3 a = fract(p.xyx * vec3(.1031,.1030,.0973));
	a += dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float field(vec2 p){
	vec2 f = fract(p);
	vec2 i = floor(p);
	f = f*f*(3.-2.*f);
	return mix(mix(hash_2(i),hash_2(i+vec2(1.,0.)),f.x),
		mix(hash_2(i+vec2(0.,1.)),hash_2(i+vec2(1.,1.)),f.x),f.y);
}

void fragment(){
	vec2 p = position_m.xz;
	vec3 n = normalize(ground_normal);
	vec2 q = vec2(.8*p.x-.6*p.y,.6*p.x+.8*p.y);
	float grove = field(q*.135);
	float fleck = field(p*1.38);
	float grain = field(q*7.3);
	float d = UV.x;
	float ridge = smoothstep(.05,.95,UV.y);
	float width = mix(2.13,1.65,ridge);
	float verge = d-width + (fleck-.5)*.16 + (grain-.5)*.15;
	float shoulder = smoothstep(-.48,.45,verge);
	float pad = smoothstep(.23,.85,COLOR.g+.19*(grain-.5));
	float paved = max(pad,1.-smoothstep(-.075,.095,verge));
	float beyond = smoothstep(.2,2.5,verge);
	float cut = 1.-smoothstep(.66,.91,n.y+.14*(fleck-.5)+.1*(grove-.5));
	// position_m is relative to the ridge. Match the southern meadow's
	// metre grid again to let exposed slopes and woodland floors differ.
	float crown = texture(canopy,(p+vec2(260.,2525.))/vec2(2320.,3098.)).r;
	float shade = smoothstep(.24,.956,crown);
	float root = smoothstep(.79,.977,crown+.103*(fleck-.5)+.089*(grain-.5));
	float wash = field(q*vec2(.254,.481)+vec2(.22,.347)*position_m.y);
	vec2 drift = vec2(grove-.5,wash-.5);
	vec2 top_uv = p*.39 + drift*vec2(.14,.051);
	vec2 humus_uv = q*.483 - drift.yx*vec2(.079,.14);
	vec2 blades_uv = p*.303 - drift*vec2(.143,.072);
	vec3 soil = texture(dirt_Diffuse,top_uv).rgb * vec3(.648,.716,.658);
	vec3 litter = texture(leaf_Diffuse,humus_uv).rgb;
	float pale = smoothstep(.33,.796,.416*grove+.34*wash+.271*fleck-.144*shade+.174*season);
	vec3 dye = mix(vec3(.187,.413,.202),vec3(.363,.497,.241),pale);
	vec3 grass = texture(leafy_grass_Diffuse,blades_uv).rgb*dye;
	float straws = texture(leafy_grass_Diffuse,q*.681+drift*.092).g;
	grass *= .786+.76*straws;
	float cover = smoothstep(.167,.763,.54*COLOR.r+.275*fleck+.26*wash+.103*(grain-.5));
	float moss = (.49+.497*cover)*mix(beyond,1.,.22)*smoothstep(.1,1.,COLOR.b);
	moss = mix(1.,moss,smoothstep(.0,.38,COLOR.b));
	moss *= 1.-.186*shade-.626*root;
	float windrow = smoothstep(.13,.59,grove*.7 + fleck*.29 + grain*.18 - .19);
	float each_leaf = smoothstep(.053,.15,litter.g+grain*.025);
	float fallen = max(.12,windrow)*mix(.35,.825,shoulder)+each_leaf*.48+.096*shade+.27*root;
	fallen = clamp(fallen,.0,1.);
	vec3 earth = mix(soil,litter*1.16,fallen);
	earth = mix(earth,grass,moss*(1.-.247*each_leaf-.093*season*shade));
	earth *= (.848+.227*wash)*(1.-.105*shade-.114*root);
	vec2 perturb = mix(texture(dirt_nor_gl,top_uv).rg-.5,
		texture(leaf_nor_gl,humus_uv).rg-.5,fallen);
	perturb = mix(perturb,texture(leafy_grass_nor_gl,blades_uv).rg-.5,moss);
	if(cut > .001){
		// Triplanar rock outcrops avoid stretched pixels on the inside of bends.
		vec3 weights = pow(abs(n),vec3(4.));
		weights /= max(.001,weights.x+weights.y+weights.z);
		vec3 m = position_m*.3;
		vec3 stone = texture(rock_Diffuse,m.zy).rgb*weights.x+
			texture(rock_Diffuse,m.xz).rgb*weights.y+texture(rock_Diffuse,m.xy).rgb*weights.z;
		vec2 chips = texture(rock_nor_gl,m.zy).rg*weights.x+
			texture(rock_nor_gl,m.xz).rg*weights.y+texture(rock_nor_gl,m.xy).rg*weights.z;
		earth = mix(earth,stone*vec3(.58,.62,.6),cut);
		perturb = mix(perturb,chips-.5,cut);
	}
	float rough = .91;
	float sheen = 0.;
	float ponding = 0.;
	if(paved>.001){
		vec2 granule = p*.34;
		vec2 flags = q*.244;
		vec3 cement = texture(concrete_Diffuse,granule).rgb*vec3(.87,.94,1.05);
		vec3 slate = texture(slate_Diffuse,flags).rgb*vec3(1.12,1.22,1.2);
		float flagstone = max(ridge,pad);
		float joint = abs(fract(UV2.x*.225+.0006*grain)-.5);
		float line = (1.-smoothstep(.0005,.0036,joint))*(1.-smoothstep(.002,.016,fwidth(UV2.x*.225)));
		cement *= 1.-line*.31;
		vec3 road = mix(cement,slate,flagstone);
		vec2 road_normal = mix(texture(concrete_nor_gl,granule).rg,
			texture(slate_nor_gl,flags).rg,flagstone)-.5;
		float spread = smoothstep(-1.32,.15,verge+(.13-grove)*.73)*(1.-pad);
		float aisle = smoothstep(.43,.82,field(p*.428 + vec2(grain*.074,wash*.111)) + .14*shade);
		float debris = min(.94,spread*(.25+each_leaf+windrow*.33)+.194*aisle*each_leaf);
		// Hairline repairs and old grit in the troughs between stones.
		float grit = smoothstep(.35,.708,grove*.35+wash*.309+fleck*.295+.121*grain);
		road *= mix(vec3(.815,.786,.682),vec3(1.046,1.048,1.04),grit);
		// Project the original route chainage onto its signed local cross
		// section. Only the registered trail receives staggered paving. On
		// the common segment and rest pads, dissolve into the original land.
		float eye_d=length(VERTEX);
		if(eye_d<47. && pad<.99 && d<2.43){
			float chain=max(.0,UV2.x);
			vec4 ref=textureLod(path_frame,vec2((chain*2.+.5)/1600.,ridge>.5?.75:.25),0.);
			vec2 along=normalize(ref.zw+vec2(.00001));
			vec2 side=vec2(along.y,-along.x);
			vec2 diff=p-ref.xy;
			float s=dot(diff,side);
			float f=chain+dot(diff,along);
			float h=abs(dot(diff,along));
			float valid=(1.-smoothstep(.091,.71,h))*(1.-smoothstep(.273,.679,abs(abs(s)-d)));
			valid*=1.-smoothstep(.013,.27,ridge*(1.-ridge));
			valid*=(1.-smoothstep(31.,47.,eye_d))*(1.-pad);
			float chip=field(p*19.83+vec2(.381,.993));
			float porous=field(q*61.92+vec2(.534,.395));
			float roughen=(grain-.5)*.0023+(chip-.5)*.0037+(porous-.5)*.0023;
			float border=smoothstep(width-.218,width-.196,abs(s)+roughen);
			vec2 tile=mix(vec2(.257,.137),vec2(.693,.351),ridge);
			tile=mix(tile,vec2(.199,.749),border);
			float band=floor(f/tile.y);
			float phase=mix(mod(band,2.)*.5,hash_2(vec2(band,2.437))*.752,ridge);
			float across=mix(s,abs(s)-width+.205,border);
			vec2 local=vec2(across,f)+vec2(roughen,roughen*.83)*(1.+ridge*1.26);
			vec2 brick=local/tile+vec2(phase*(1.-border),0.);
			vec2 cell=floor(brick);
			vec2 d0=fract(brick);
			float kiln=hash_2(cell);
			float oxide=hash_2(cell+vec2(1.413,.323));
			vec2 delta=min(d0,1.-d0)*tile;
			float mortar=min(delta.x,delta.y);
			float wear=.0031+.0013*kiln+.0027*ridge;
			float aa=clamp(max(fwidth(s),fwidth(f))*.467,.001,.025);
			float coverage=1.-smoothstep(.008,.05,aa);
			float edge=(1.-smoothstep(wear-aa,wear+aa,mortar))*coverage;
			float bevel=(1.-smoothstep(wear,.012+aa,mortar))*coverage;
			vec2 axis=delta.x<delta.y?side*sign(d0.x-.5):along*sign(d0.y-.5);
			float pore=(1.-smoothstep(.004,.019,aa))*smoothstep(.55,.79,porous);
			vec3 fired=mix(vec3(.813,.769,.713),vec3(.953,.904,.794),kiln);
			fired=mix(fired,vec3(.912,.94,.926),oxide*.833+ridge*.143);
			fired=mix(fired,vec3(.686,.674,.604),border*.756);
			float traffic=1.-smoothstep(width*.14,width*.941,abs(s)+.137*grove);
			fired*=.962+.084*traffic-.149*pore;
			fired*=mix(.905,1.12,oxide)*(.956+.093*chip);
			vec3 paved_tone=road*fired;
			vec3 joint_tone=mix(soil*.69,vec3(.039,.054,.021),.54*shade+.172*shoulder);
			paved_tone=mix(paved_tone,joint_tone,.823*edge);
			// Sand and moss adhere preferentially in the uphill gutter.
			float mossy=smoothstep(.46,.89,.46*wash+.51*fleck+.209*shade)*border;
			paved_tone=mix(paved_tone,earth,.396*mossy);
			paved_tone*=1.-.211*bevel;
			road=mix(road,paved_tone,valid);
			road_normal+=vec2(axis.x,-axis.y)*(.158*bevel*(1.-.57*edge))*valid;
			// Wind-blown retained needles and stains break the line at the
			// shoulders without changing the physical width of the trail.
			debris=max(debris,valid*spread*smoothstep(.524,.83,.24*grove+.52*fleck+.362*chip)*.778);
		}
		if(damp>.005){
			float drain = smoothstep(.934,.996,n.y);
			float depth = .52*wash+.281*fleck+.179*grain+.146*shoulder+.078*shade;
			sheen = damp*smoothstep(.246,.67,depth);
			ponding = smoothstep(.638,.694,depth)*drain*sheen*(1.-debris);
			vec2 rings = vec2(field(q*8.9+TIME*.53),field(p*9.21-TIME*.39));
			road_normal = mix(road_normal,(rings-.5)*.035,ponding*.981);
			road *= mix(vec3(.75,.77,.786),vec3(.359,.394,.391),sheen);
			road *= 1.-.192*ponding;
		}
		road *= (.86+.14*grove+.075*fleck)*(1.-spread*.19);
		earth = mix(earth,mix(road,litter*1.2,debris),paved);
		perturb = mix(perturb,mix(road_normal,perturb,debris),paved);
		rough = mix(rough,mix(.81,.74,flagstone),paved);
	}
	vec3 world_bump = vec3(perturb.x,0.,-perturb.y);
	vec3 mapped = normalize(n+1.03*(world_bump-n*dot(n,world_bump)));
	NORMAL = normalize((VIEW_MATRIX*vec4(mapped,0.)).xyz);
	ALBEDO = earth*mix(.749+.273*grove+.098*fleck,1.,paved)*(1.-.239*damp*(1.-paved));
	AO = clamp(UV2.y*(.91+.09*grove)*(1.-(.095*shade+.13*root)*(1.-paved)),.43,1.);
	AO_LIGHT_AFFECT = .25;
	SPECULAR = .23+.217*sheen*paved;
	ROUGHNESS = mix(rough-.235*damp*(1.-paved),mix(.327,.097,ponding),paved*sheen);
	if(season>.5) ALBEDO=scatter_litter(ALBEDO,p,.07+.46*windrow,length(VERTEX));
}
