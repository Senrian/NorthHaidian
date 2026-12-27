shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_opaque;
uniform sampler2D reflection:filter_linear,repeat_disable;
uniform float night=0.0;
uniform float wet=0.0;
uniform vec3 river_color:source_color;
uniform vec3 sun;
uniform vec3 haze:source_color;
uniform float mirror_ok=0.0;
uniform vec2 wake=vec2(0.);
uniform vec2 travel=vec2(0.);
uniform vec2 splash=vec2(0.);
uniform float ring_age=10.;
varying vec3 wp;
float hash(vec2 i){
	vec3 p=fract(vec3(i.xyx)*vec3(.1031,.11369,.13787));
	p+=dot(p,p.yzx+19.19);
	return fract((p.x+p.z)*p.y);
}
float value(vec2 v){
	vec2 i=floor(v),a=fract(v);a=a*a*(3.-2.*a);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),a.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.)),a.x),a.y);
}
vec2 ripple(vec2 p,float t){
	vec2 a=vec2(.741,.672),b=vec2(-.375,.926),c=vec2(.19,-.98);
	vec2 g=sin(dot(p,a)*3.67+t*1.81)*a*.017;
	g+=sin(dot(p,b)*1.23-t*1.2)*b*.023;
	float sm=value(p*.31+vec2(0.,t*.08));
	g+=sin(dot(p,c)*6.63+t*2.1+sm*6.)*c*.014;
	g+=sin(dot(p,vec2(-4.2,9.05))-t*3.99+sm*13.)*a*.008;
	g+=sin(dot(p,b)*14.3-t*4.2+sm*18.)*b*.013;
	g+=vec2(value(p*vec2(2.,6.)+vec2(t*.9,.1)),value(p*3.62-t*.31))*.087-.0435;
	return g*(.62+sm*.72);
}
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	float t=TIME;
	vec2 p=wp.xz;
	float d=distance(wp,CAMERA_POSITION_WORLD);
	float fine=1.-smoothstep(33.,450.,d);
	vec2 g=ripple(p,t);
	g*=.32+.68*fine;
	if(wet>.1){
		vec2 w=p*2.8;
		float off=fract(hash(floor(w))+t*1.28);
		vec2 pos=fract(w)-.5;
		float v=length(pos);
		g+=wet*pos*exp(-abs(v-off*.5)*60.)*(1.-off)*fine;
	}
	float rad=distance(p,splash);
	g+=.14*(p-splash)*sin((rad-ring_age*1.7)*21.)*exp(-abs(rad-ring_age*1.7)*3.-ring_age*.5);
	vec3 v=normalize(CAMERA_POSITION_WORLD-wp);
	vec3 n=normalize(vec3(g.x,1.,g.y));
	vec3 r=reflect(-v,n);
	vec3 camn=mat3(VIEW_MATRIX)*vec3(g.x,0.,g.y);
	vec2 uv=vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
	vec2 offset=vec2(camn.x*.13,dot(g,normalize(v.xz+vec2(.000001)))*.94);
	offset*=.43+.83*smoothstep(0.,.33,v.y);
	uv+=offset;
	vec3 source=texture(reflection,clamp(uv,vec2(.001),vec2(.999))).rgb;
	vec3 sample2=texture(reflection,clamp(uv+offset*.2,vec2(.001),vec2(.999))).rgb;
	vec3 mirrored=mix(source,sample2,.32);
	float fresnel=pow(1.-clamp(dot(n,v),0.,1.),3.);
	// Two streams meet at the quay. Allow the interface to broaden downstream.
	float down=max(0.,p.x-1060.);
	vec2 cur=p-vec2(t*1.68,0.);
	float curl=value(cur*vec2(.009,.018))-.5;
	float front=250.+min(130.,down*.155)+(curl*73.+sin(cur.x*.013)*29.)*smoothstep(0.,80.,down);
	front+=(value(cur*.093)-.5)*7.+sin(cur.x*.203)*.49;
	float width=2.6+down*.038;
	float river=smoothstep(-width,width,p.y-front);
	float fleck=value(cur*vec2(.045,.074))-.5;
	vec3 green=vec3(.377,1.173,1.354);
	vec3 silt=vec3(3.87,1.04,.521);
	vec3 col=river_color*mix(green,silt,river)*(.845+fleck*.177+curl*.172);
	// Streaks of foam in the shear band, swept from the point of the quay.
	float interface_distance=abs(p.y-front);
	float eddy=(1.-smoothstep(0.,width*2.3,interface_distance))*smoothstep(1.,12.,down);
	float streak=value(cur*vec2(.26,2.2)+vec2(.03,2.8*curl));
	col+=vec3(.052,.062,.049)*eddy*smoothstep(.42,.81,streak)*(.96-night*.83);
	float sky=clamp(r.y*2.2+.19,0.,1.);
	vec3 fallback=haze*(.24+sky*.69);
	vec3 bounced=mix(fallback,mirrored,mirror_ok);
	bounced*=mix(vec3(.52,.598,.614),vec3(.987),night);
	col=mix(col,bounced,mix(.109+.34*fresnel,.238+.571*fresnel,night));
	col=mix(col,haze*(.47-.29*night),1.-exp(-d*(.00021+wet*.00043)));
	vec3 sglint=mix(vec3(4.,3.1,1.9),vec3(.37,.5,.84),night);
	col+=sglint*pow(max(dot(r,sun),0.),1100.)*(1.-wet*.9);
	vec2 rel=p-wake;
	float behind=-dot(rel,travel);
	float lateral=abs(dot(rel,vec2(travel.y,-travel.x)));
	float foam=(1.-smoothstep(0.,1.7,abs(lateral-2.6-behind*.122)))*smoothstep(-11.,1.,behind)*(1.-smoothstep(13.,74.,behind));
	col+=vec3(.72,.83,.8)*foam*value(p*2.66+t*.61)*(.5-night*.4);
	ALBEDO=col;
}
