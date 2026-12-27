shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D scan : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color=vec4(.83,.79,.71,1.);
uniform float frequency=.78;
uniform float patina=0.;
uniform float carved=0.;
uniform float joint=0.;
uniform float rain=0.;
uniform float relief_gain=.17;
varying vec3 position_ws;
varying vec3 face_ws;
varying vec3 point;
varying vec3 face;

float hash(vec2 p) {
	vec3 c=fract(vec3(p.xyx)*vec3(.14159,.1031,.0973));
	c+=dot(c,c.yzx+31.71);
	return fract((c.x+c.y)*c.z);
}
float haze(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.)),f.x),f.y);
}

void vertex(){
	position_ws=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face_ws=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	point=VERTEX;
	face=NORMAL;
}

void fragment(){
	vec3 w=normalize(face_ws);
	vec3 p=position_ws;
	// The bridge uses its own longitudinal axis for course joints, even on
	// sloping surfaces. The grain and wetting remain in fixed world space.
	vec2 uv=abs(w.y)>.66?p.xz:(abs(w.x)>abs(w.z)?p.zy:p.xy);
	vec2 st=uv*frequency;
	vec3 grain=texture(wall,st).rgb;
	vec3 bump=texture(relief,st).rgb*2.-1.;
	float macro=haze(uv*1.23)+.47*haze(uv*3.8)+.23*haze(uv*12.);
	float stain=haze(vec2(uv.x*4.14,uv.y*.63)+macro*.31);
	float tone=clamp(dot(grain,vec3(.45,.46,.09))*2.57,.43,1.42);
	float micro=clamp(.69+.42*tone+.125*(macro-.93),.48,1.31);
	vec3 flecks=texture(scan,uv*.454+vec2(.81,.19)).rgb;
	float mineral=clamp(dot(flecks,vec3(.44,.46,.1))*3.44,.214,1.51);
	float wash=haze(vec2(uv.x*3.95,uv.y*.61)+.15*grain.r+.231*mineral);
	float grime=(1.-smoothstep(.14,.38,wash+.18*mineral))*(.162+.328*stain);
	vec3 colour=tint.rgb*micro*(.91+.238*(mineral-.625))*(1.-grime);
	colour=mix(colour,colour*vec3(.703,.749,.455),smoothstep(.029,.138,flecks.g-flecks.b)*.676);
	float wet=mix(.74,1.,abs(w.y))*rain;
	if(patina>.5){
		float streak=haze(vec2(uv.x*6.,uv.y*2.4)+macro*.414);
		float verdigris=smoothstep(.95,1.58,macro+.34*streak-.12*w.y-tint.g);
		colour=mix(colour,vec3(.055,.101,.078),verdigris*.87);
		colour+=vec3(.118,.065,.038)*pow(max(w.y,.0),4.)*smoothstep(.84,1.38,macro);
	}else{
		float tide=1.-smoothstep(.17,.59,p.y-.19*stain);
		colour*=mix(vec3(1.),vec3(.495,.515,.422),tide);
		colour*=1.-.235*smoothstep(.63,.914,stain);
		wet=max(wet,tide*.77);
	}
	if(joint>.1){
		vec2 tile=vec2(point.z,point.y);
		if(abs(face.y)>.67)tile=point.xz;
		tile.y/=.358;
		tile.x=tile.x*.927+floor(tile.y)*.463;
		float id=hash(floor(tile));
		vec2 edge=min(fract(tile),1.-fract(tile))*vec2(1.08,.358);
		float line=min(edge.x,edge.y);
		float anti=clamp(fwidth(line),.001,.036);
		float seam=1.-smoothstep(.005-anti,.009+anti,line);
		colour*=mix(.896,1.068,id)*(1.-seam*.61);
	}
	if(carved>.0)colour*=mix(1.,COLOR.r,carved);
	vec3 bend=abs(w.y)>.66?vec3(bump.x,0.,bump.y):(abs(w.x)>abs(w.z)?vec3(0.,bump.y,bump.x):vec3(bump.x,bump.y,0.));
	NORMAL=normalize((VIEW_MATRIX*vec4(normalize(w+bend*relief_gain),0.)).xyz);
	if (dot(NORMAL,VIEW)<0.) NORMAL=-NORMAL;
	ALBEDO=max(vec3(.009),colour*(1.-.34*wet));
	ROUGHNESS=clamp(.832-.19*patina+.073*(stain-.5)-.282*wet,.245,.93);
	METALLIC=patina*.81;
	SPECULAR=.244+.165*wet;
}
