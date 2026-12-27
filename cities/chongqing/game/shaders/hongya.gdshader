shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;

uniform sampler2D wood : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D board : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D board_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slate_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stucco : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stucco_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float night=0.0;
uniform float wet=0.0;
varying flat vec4 data;
varying vec3 wp;
varying vec3 boxp;
varying vec3 axis;
varying flat vec3 size_m;
varying vec2 meters;

float lum(vec3 c) {return dot(c, vec3(0.28,0.58,0.14));}
float hash(vec2 p) {
	vec3 v=fract(vec3(p.xyx)*vec3(.103,.343,.113));
	v+=dot(v,v.yzx+19.19);
	return fract((v.x+v.y)*v.z);
}
float grid(float t,float w) {
	float edge=abs(fract(t+.5)-.5);
	float aa=min(.4, fwidth(t)*.52+.001);
	return 1.-smoothstep(w-aa,w+aa,edge);
}
float panel(vec2 uv) {
	float m=grid(uv.x*1.28,.026);
	float j=grid(uv.y*1.72,.027);
	float lower=smoothstep(.42,.86,abs(uv.y));
	float diamond=max(grid((uv.x+uv.y)*3.84,.046),grid((uv.x-uv.y)*3.84,.046));
	float zone=1.-smoothstep(.167,.189,abs(fract(uv.x*1.28)-.5));
	float rails=max(grid((uv.y+.05)*.86,.022),grid(uv.x*3.84,.036));
	return clamp(max(max(m,j),mix(rails,max(diamond*zone,rails),lower)),0.,1.);
}

// Ray through one pane into a shallow wood-panelled room. The mullions remain
// on the actual window plane while a painted wall and shade sit behind them.
vec3 guest_room(vec2 coord,vec3 ray,float seed,vec3 cloth) {
	vec3 start=vec3(coord,0.);
	vec3 side=(step(vec3(0.),ray)-start)/(ray+vec3(.00001));
	float stop=min(side.z,min(side.x,side.y));
	vec3 hit=clamp(start+max(0.,stop)*ray,vec3(0.),vec3(1.));
	float base=1.-smoothstep(.02,.36,hit.y);
	float rafter=max(grid(hit.x*4.,.042),grid(hit.y*3.,.04));
	float paneling=smoothstep(.55,.84,hit.y);
	float shade=.58+.23*hit.z-.26*rafter-.31*paneling;
	vec3 room=cloth*shade;
	float flank=1.-smoothstep(.017,.11,min(hit.x,1.-hit.x));
	room*=1.-.55*flank;
	float tile=grid(hit.x*3.5,.01);
	room=mix(room,cloth*vec3(.19,.14,.088)*(.61+.24*tile),base);
	vec2 lamp=coord+ray.xy*.39;
	float pos=.34+.32*seed;
	float bulb=1.-smoothstep(.049,.073,length((lamp-vec2(pos,.27))*vec2(1.41,1.)));
	float line=(1.-smoothstep(.002,.007,abs(lamp.x-pos)))*(1.-step(.27,lamp.y));
	room+=cloth*vec3(1.9,1.4,.91)*bulb;
	room*=1.-.69*line;
	// Warm light fading from the back wall, behind a gauze curtain.
	room+=cloth*.54*exp(-length((hit.xy-vec2(pos,.38))*vec2(4.12,3.72)));
	float drape=smoothstep(.291,.474,abs(coord.x-.5));
	room=mix(room,cloth*vec3(.58,.25,.135)*(.67+.33*sin(coord.x*41.+seed)),drape*.9);
	return room;
}

void vertex() {
	data=INSTANCE_CUSTOM;
	int shape=int(data.z+.5);
	axis=abs(NORMAL);
	size_m=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	boxp=VERTEX;
	if(int(data.x+.5)==6 && shape==0) {
		// Keep individual eave lines visible after they become sub-pixel.
		float depth=length((VIEW_MATRIX*MODEL_MATRIX[3]).xyz);
		float aim=clamp(depth*.00137,.015,.27);
		VERTEX*=mix(vec3(1.),max(vec3(1.),vec3(aim)/max(vec3(.012),size_m)),night*.95);
	}
	if(shape==4) {
		float f=data.y*12.;
		float off=.085*sin(8.*VERTEX.y+f)*cos(VERTEX.z*13.+VERTEX.x*2.)+.04*sin(17.*VERTEX.x-f);
		VERTEX+=NORMAL*off;
		VERTEX.xz*=1.+.17*VERTEX.y;
	}
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 rel=VERTEX*size_m;
	if(shape==0) {
		meters=vec2(dot(rel,TANGENT),-dot(rel,BINORMAL));
	} else {
		meters=vec2(UV.x*size_m.x*3.141593,(UV.y-.5)*size_m.y);
	}
}

void fragment() {
	int mode=int(data.x+.5);
	int shape=int(data.z+.5);
	float seed=data.y;
	vec3 tint=COLOR.rgb;
	vec3 al=tint;
	vec3 light=vec3(0.);
	vec3 nr=vec3(.5,.5,1.);
	float ndepth=0.;
	float rough=.56;
	float metal=.0;

	float floor_level=fract((wp.y-7.0+.02)/4.6);
	float cap=pow(floor_level,4.);
	float sill=pow(1.-floor_level,5.);
	vec2 t=meters;
	if(mode==0||mode==1) {
		if(mode==0) {
			vec2 wooduv=t;
			if(size_m.y>max(size_m.x,size_m.z)) wooduv=vec2(t.y,-t.x);
			wooduv=wooduv*vec2(.35,.57)+vec2(seed*.82,seed*1.9);
			vec3 photo=texture(wood,wooduv).rgb;
			al=tint*(.46+3.0*lum(photo)+.88*photo);
			nr=texture(wood_n,wooduv).rgb;
			ndepth=.57;
		} else {
			vec2 planks=vec2(t.x,t.y)*.4+vec2(seed,0.);
			vec3 photo=texture(board,planks).rgb;
			al=tint*(.43+2.1*lum(photo)+1.1*photo);
			nr=texture(board_n,planks).rgb;
			ndepth=.83;
		}
		rough=.51+.19*(1.-nr.z)-wet*.19;
		// Bounce from copper troughs along the balconies, with pools at each bracket.
		float rhythm=.5+.5*cos(wp.x*1.31+wp.z*.42);
		float edge=1.-smoothstep(.32,.515,max(abs(boxp.x),abs(boxp.y)));
		light=al*vec3(1.0,.66,.39)*(.22+1.44*cap+.88*sill+.19*rhythm+.08*edge)*night;
		if(mode==1 && size_m.x>6. && size_m.z>5.) light*=.52;
	} else if(mode==2) {
		vec2 st=axis.y>.5?wp.xz*.315:t*.43;
		vec3 stone=texture(slate,st).rgb;
		nr=texture(slate_n,st).rgb;
		ndepth=.84;
		al=tint*(.23+stone*3.22);
		rough=.49-wet*.34+.13*nr.g;
		float rim=pow(.5+.5*cos((wp.x+floor(wp.z/5.))*1.25),2.);
		float lamp=exp(-.47*pow(abs(fract((wp.z-.02)*.191)-.5)*5.24,2.));
		light=al*vec3(.96,.53,.27)*(.175+rim*lamp*.5)*night;
	} else if(mode==3) {
		vec2 uv=axis.z>.5?vec2(wp.x,-wp.y)*.27:vec2(wp.z,-wp.y)*.27;
		if(axis.y>.5)uv=wp.xz*.27;
		vec3 b=texture(wall,uv).rgb;
		al=tint*(.19+4.35*b);
		nr=texture(wall_n,uv).rgb;
		ndepth=.85;
		rough=.83-.26*wet;
		light=al*vec3(.26,.14,.096)*(.66+cap+sill)*night;
	} else if(mode==4) {
		vec2 uv=t*.33;
		vec3 plaster=texture(stucco,uv).rgb;
		al=tint*(.12+1.32*plaster)*(1.-.22*cap-.18*sill);
		nr=texture(stucco_n,uv).rgb;
		ndepth=.79;
		light=al*vec3(1.,.56,.29)*(.115+.37*cap+.12*sill)*night;
		rough=.87;
	} else if(mode==5) {
		metal=.7; rough=.31;
		light=al*vec3(.36,.28,.18)*night;
	} else if(mode==6) {
		// Luminous strips retain slight scalloping from individual diodes.
		float slant=abs(dot(t,vec2(24.,17.)));
		float teeth=1.-.17*grid(slant,.1)*(1.-min(fwidth(slant),1.));
		al=tint*.36;
		metal=.34;
		light=tint*(.01+night*data.w)*teeth;
		rough=.36;
	} else if(mode==7) {
		vec2 uv=t+vec2(.38,0.);
		float lattice=panel(uv);
		float stripe=sin(uv.x*21.+seed*6.)*.08;
		float lot=hash(floor(uv*vec2(1.28,.6)+vec2(seed*82.,.4)));
		float warm=.5+.5*sin(wp.x*1.06+seed*8.);
		float shade=1.-smoothstep(.51,.78,abs(boxp.y)*1.7);
		// Reflections remain visible in unlit windows.
		vec3 sky=mix(vec3(.034,.067,.087),vec3(.178,.23,.258),smoothstep(-.56,.51,boxp.y));
		vec3 paper=mix(sky,tint*(.39+lot*.26+stripe),data.w);
		vec3 room=vec3(0.);
		float fade=1.-smoothstep(34.,64.,length(VERTEX));
		if(fade>.001 && axis.z>.5 && size_m.x>1.6) {
			vec2 coord=t/max(size_m.xy,vec2(.1))+.5;
			vec3 ray=vec3(-dot(VIEW,TANGENT),dot(VIEW,BINORMAL),max(dot(NORMAL,VIEW),.15));
			ray.xy*=1.93/size_m.xy;
			room=guest_room(coord,ray,seed,tint);
			float glass=pow(1.-abs(dot(NORMAL,VIEW)),2.);
			paper=mix(paper,mix(room,sky*(1.+.48*seed),.18+glass*.52),fade*.86);
		}
		vec3 mullion=vec3(.058,.023,.016);
		al=mix(paper,mullion,lattice);
		light=tint*(.25+.26*warm+.23*lot+stripe)*(.18+.82*shade)*night*(1.-lattice)*data.w;
		light=mix(light,room*(.65+.15*seed)*night*(1.-lattice)*data.w,fade*.73);
		light+=mullion*night*lattice*.5;
		rough=mix(.118,.61,lattice);
		metal=.34*(1.-lattice);
	} else if(mode==8) {
		// Bamboo ribs, folded red paper and woven gold braid on the shade.
		float ring=abs(UV.y-.5);
		float rib=grid(UV.x*16.,.036);
		float band=max(grid((ring-.323)*12.,.126)*step(.29,ring)*step(ring,.45),grid((ring-.382)*17.,.17)*step(.358,ring)*step(ring,.40));
		float grooves=.91+.09*sin(UV.y*142.);
		float ao=1.-smoothstep(.12,.5,ring);
		al=mix(tint,vec3(.92,.49,.118),band*.84)*(1.-rib*.35)*grooves;
		light=al*(.125+night*2.39)*(.26+.85*ao)*data.w+vec3(.85,.22,.038)*(1.-rib)*pow(ao,2.)*night*.49;
		rough=.66;
	} else if(mode==9) {
		vec2 uv=meters*.24+vec2(seed*2.,seed);
		vec3 r=texture(rock,uv).rgb;
		al=tint*(.18+3.85*r);
		nr=texture(rock_n,uv).rgb;
		ndepth=1.15;
		rough=.69-.23*wet;
		light=al*vec3(.53,.44,.27)*night;
	} else if(mode==10) {
		float pleat=.88+.12*cos(meters.x*16.);
		float pin=grid(meters.x*2.51,.027);
		vec3 fabric=texture(stucco,t*.65).rgb;
		al=mix(tint,vec3(.77,.51,.24),pin*.71)*pleat*(.4+fabric);
		light=al*vec3(.63,.37,.21)*night;
		rough=.86;
	} else if(mode==11) {
		rough=.24;
		metal=.093;
		light=al*vec3(.56,.32,.18)*night;
	} else if(mode==12) {
		vec2 r=wp.xz*vec2(.18,.39);
		vec3 ripple=texture(rock_n,r+TIME*vec2(.035,.063)).rgb;
		vec3 wave=texture(rock_n,r.yx*.81+TIME*vec2(-.051,.019)).rgb;
		nr=mix(ripple,wave,.45);
		ndepth=.72;
		float caustic=pow(clamp(1.45*abs(ripple.x-wave.z),0.,1.),3.);
		al=tint*(.51+caustic*.48)+vec3(.06,.13,.11)*smoothstep(.38,.52,abs(boxp.z));
		light=al*vec3(.35,.87,1.04)*(.61+caustic*.42)*night;
		rough=.128;
		metal=.33;
	} else if(mode==13) {
		// Lacquered relief bands echo the diamond tracery of the railings.
		vec2 uv=meters*2.15;
		float carved=max(grid(uv.x+uv.y,.054),grid(uv.x-uv.y,.054));
		float inner=max(grid(uv.x,.046),grid(uv.y,.046));
		float gilt=carved*inner;
		al=mix(tint,vec3(.56,.22,.049),carved*.4+gilt*.4);
		light=al*vec3(.84,.49,.24)*night;
	} else {
		rough=.37;
		light=al*vec3(.41,.52,.33)*night;
	}
	ALBEDO=al;
	EMISSION=light;
	METALLIC=metal;
	ROUGHNESS=rough;
	NORMAL_MAP=nr;
	NORMAL_MAP_DEPTH=ndepth;
}
