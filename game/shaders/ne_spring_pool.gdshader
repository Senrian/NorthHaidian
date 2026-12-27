shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D current_map:filter_linear_mipmap,repeat_enable;
uniform sampler2D slate:source_color,filter_linear_mipmap,repeat_enable;
uniform vec4 rings[4];
uniform float rain=0.;
varying vec3 place;

void vertex(){
	place=VERTEX;
	float body=smoothstep(.02,.24,UV.x);
	VERTEX.y+=body*(.006*sin(VERTEX.x*2.38+VERTEX.z*1.88+TIME*2.)+.004*cos(VERTEX.x*5.13-TIME*3.34));
}

void fragment(){
	float depth=UV.x;
	if(depth<=.001)discard;
	vec2 p=place.xz;
	float t=TIME;
	float channel=1.-smoothstep(1.,18.,p.x);
	vec2 drift=vec2(.032+.14*channel,.007);
	vec4 broad=texture(current_map,p*vec2(.185,.237)+drift*t);
	vec4 curl=texture(current_map,p*.629+drift*t*.630+broad.rg*.073);
	vec4 small=texture(current_map,p*1.54-vec2(.045,.109)*t+curl.rg*.049);
	vec2 a=p-vec2(22.51,-2.53);
	vec2 b=p-vec2(22.90,1.846);
	float da=length(a),db=length(b);
	vec2 impact=da<db?a:b;
	float d=min(da,db);
	vec2 outward=impact/max(.016,d);
	float plume=1.-smoothstep(.27,3.36+.63*rain,d+.97*(broad.b-.5));
	vec4 froth=texture(current_map,vec2(p.y*.78,d-t*.735)+.263*curl.rg);
	vec2 slopes=(.116*(broad.rg-.5)+.084*(curl.rg-.5)+.058*(small.rg-.5))*(.86+rain*.96+.45*channel);
	float rings0=sin(8.21*da-8.42*t+curl.b)/(1.+.18*da*da)+cos(6.3*db-7.92*t)/(1.+.17*db*db);
	slopes+=.075*rings0*outward+.451*plume*(froth.rg-.5);
	float foam=plume*smoothstep(.26,.74,froth.a*.63+small.b*.53+curl.a*.63);
	foam+=.79*(1.-smoothstep(.01,.74,d));
	for(int i=0;i<4;i++){
		vec4 hit=rings[i];
		if(hit.w<.1)continue;
		vec2 v=p-hit.xy;
		float r=length(v);
		float edge=r-hit.z*1.23;
		float crest=(1.-smoothstep(.01,.34,abs(edge)))*(1.-smoothstep(.12,1.55,hit.z));
		slopes+=v/max(.01,r)*.33*crest*sin(edge*51.);
		foam+=crest*(1.-smoothstep(.0,.45,hit.z));
	}
	vec3 n=normalize(vec3(slopes.x,1.,slopes.y));
	NORMAL=normalize(mat3(VIEW_MATRIX)*n);
	float incidence=clamp(1.-dot(NORMAL,VIEW),0.,1.);
	float fresnel=pow(incidence,3.);
	vec3 color=mix(vec3(.09,.217,.173),vec3(.013,.106,.116),smoothstep(.012,.94,depth));
	vec3 ray=reflect(-normalize(mat3(INV_VIEW_MATRIX)*VIEW),n);
	vec3 reflection=mix(vec3(.048,.101,.079),vec3(.304,.444,.501),smoothstep(.22,.81,ray.y));
	// Trace the two drops along the same ballistic arcs as the air-side sheets.
	if(ray.x>.19 && p.x>3.25){
		float dx=max(.06,ray.x);
		vec3 hit=place+ray*max(0.,(25.3-p.x)/dx);
		bool upper=hit.y>3.13;
		float lip=upper?12.43:3.17;
		float age=sqrt(max(0.,2.*(lip-hit.y)/9.81));
		float crest=upper?29.45:24.48;
		float f=upper?2.63:2.22;
		vec3 flow=place+ray*max(0.,(crest-f*age-p.x)/dx);
		float center=upper?abs(flow.z+1.12-.63*age):min(abs(flow.z+2.21+.41*age),abs(flow.z-1.32-.63*age));
		vec2 bed=vec2(hit.z*.263,hit.y*.39+hit.z*.04);
		vec3 pigment=texture(slate,bed+small.rg*.036).rgb;
		float bank=1.-smoothstep(14.,18.9,hit.y+1.91*curl.b);
		vec3 granite=mix(pigment*vec3(.428,.51,.481),vec3(.024,.078,.047),smoothstep(.39,.87,broad.b));
		float streak=texture(current_map,vec2(flow.z*.7,age-t)).b;
		float veil=(1.-smoothstep(.29,1.38,center+streak*.36))*(1.-smoothstep(lip-.09,lip+.15,flow.y));
		reflection=mix(reflection,mix(granite,vec3(.53,.649,.693),veil*(.49+.48*streak)),bank*smoothstep(.19,.56,ray.x));
	}
	float shade=smoothstep(3.6,5.34,abs(p.x));
	float gleam=(.24+.53*fresnel)*shade;
	foam=clamp(foam+.16*(1.-smoothstep(.01,.14,depth))*curl.a,0.,1.);
	ALBEDO=mix(mix(color,reflection,gleam)*(.55+.45*shade),mix(vec3(.451,.59,.59),vec3(.91,.95,.96),small.b),foam);
	ROUGHNESS=.084+.10*rain+.313*foam;
	SPECULAR=.51-.29*foam-.21*gleam;
	ALPHA=mix(.21+.24*depth+.43*fresnel,.968,foam)*smoothstep(.001,.1,depth);
}
