shader_type spatial;
render_mode cull_disabled;
uniform vec3 pigment : source_color;
uniform float depth=.26;
uniform int family=0;
uniform float wiggle=0.;
varying vec3 pos;

void vertex(){
	pos=VERTEX;
	float tail=smoothstep(.01,.49,pos.x);
	VERTEX.z+=tail*tail*.088*sin(wiggle-pos.x*6.);
	VERTEX.y+=tail*.024*cos(wiggle*.74+pos.x*6.);
}

void fragment(){
	vec2 p=vec2(pos.x,pos.y/depth);
	float y=smoothstep(-.42,.48,p.y);
	vec3 ivory=vec3(.79,.79,.646);
	vec3 c=mix(ivory,pigment,smoothstep(-.44,-.08,p.y));
	c=mix(c,pigment*vec3(.21,.29,.27),smoothstep(.035,.47,p.y));
	float sp=sin(p.x*39.+sin(p.y*12.)*1.1)+cos(p.y*17.+p.x*3.)+sin(dot(p,vec2(7.23,21.5)));
	if(family==2){
		c=mix(ivory,vec3(.82,.084,.019),smoothstep(.0,.49,sp));
		c=mix(c,vec3(.037,.033,.022),smoothstep(1.95,2.16,-sp));
	}
	if(family==8)c*=mix(1.,.25,smoothstep(.42,.63,sp));
	if(family==3||family==4){
		c=mix(c,vec3(.058,.121,.147),smoothstep(.22,.68,sin(p.x*76.+p.y*1.42))*.65);
		c=mix(c,vec3(.774,.261,.161),smoothstep(-.4,-.21,p.y)*(1.-smoothstep(-.21,.15,p.y))*.49);
	}
	vec2 sc=vec2(p.x*46.,p.y*depth*49.);
	sc.x+=mod(floor(sc.y),2.)*.5;
	vec2 uv=fract(sc)-.5;
	float crescent=abs(length(uv+vec2(.26,0.))-.57);
	float scale=smoothstep(-.24,-.17,p.x)*(1.-smoothstep(.19,.35,p.x));
	if(family==5)scale*=.14;
	float glint=scale*(1.-smoothstep(.012,.085,crescent));
	float thread=1.-smoothstep(.0,.019,abs(p.y-.006-.11*p.x*p.x));
	c=c*(1.-.18*glint)+.079*glint+scale*.039*thread;
	float sheen=pow(1.-abs(dot(NORMAL,VIEW)),2.);
	ALBEDO=c+sheen*vec3(.029,.086,.083);
	ROUGHNESS=clamp(.278-glint*.142-.022*sin(pos.y*43.),.085,.91);
	METALLIC=.165;
	SPECULAR=.68;
}
