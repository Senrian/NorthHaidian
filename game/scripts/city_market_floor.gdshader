shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D granite:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D veins:hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D clay:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D brick:hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D mineral:source_color,repeat_enable,filter_linear_mipmap;
uniform float wet=0.;
varying vec2 p;
void vertex(){p=VERTEX.xz;}
float groove(float pos,float radius){
	float s=max(.00061,fwidth(pos)*.722);
	return 1.-smoothstep(radius-s,radius+s,abs(pos));
}
void fragment(){
	// A common slab datum continues across the shop thresholds. Twin
	// drainage channels follow the colonnade and circle the central court.
	if(p.x < -41.8 && p.y>12.06-(p.x+41.8)*.328-abs(p.x+41.8)*.666)discard;
	vec2 k=abs(p);
	vec2 q=p-vec2(.0,10.973);
	float r=length(q);
	float rib=groove(r-3.243,.068)+groove(r-3.412,.021);
	float strip=groove(p.y-5.451,.109)+groove(p.y-8.94,.082);
	float arc=1.-smoothstep(3.519,3.558,r);
	vec2 uv=p*.417;
	vec3 rock=texture(granite,uv).rgb;
	vec3 rip=texture(veins,uv).xyz;
	vec3 varve=texture(mineral,p*.093).rgb;
	float dirt=dot(varve,vec3(.29,.63,.08));
	vec3 stone=mix(rock,vec3(dot(rock,vec3(.27,.64,.09))),.62)*vec3(1.069,1.037,.99);
	vec2 axis=mat2(vec2(.714,.7),vec2(-.7,.714))*p*.47;
	vec3 brickwork=texture(clay,axis).rgb*vec3(.917,.781,.634);
	float service=smoothstep(9.81,9.87,p.y)*(1.-smoothstep(15.66,15.73,p.y))*smoothstep(4.377,4.462,k.x);
	float paving=max(service,arc);
	float cut=groove(fract(p.x*.271)-.5,.002)*.66;
	float hem=clamp(rib+strip*(1.-arc)+cut*service,.0,1.);
	vec3 body=mix(stone,brickwork,paving);
	body=mix(body,vec3(.071,.072,.064)+rock*.163,hem);
	float stains=smoothstep(.21,.59,dirt);
	float back=smoothstep(-11.61,-10.48,p.y);
	float front=1.-smoothstep(3.66,4.79,p.y);
	float side=1.-smoothstep(50.44,51.38,k.x);
	float cutout=smoothstep(13.65,13.97,k.x)*(1.-smoothstep(17.78,18.08,k.x))*smoothstep(-5.54,-4.69,p.y);
	float shelter=front*back*side*(1.-cutout);
	float damp=wet*(1.-shelter*.946);
	ALBEDO=body*(.856+.268*stains)*(1.-damp*(.227+.096*stains));
	NORMAL_MAP=mix(rip,texture(brick,axis).rgb,paving);
	NORMAL_MAP_DEPTH=.511;
	AO=1.-.091*hem;
	SPECULAR=.219+.36*damp;
	ROUGHNESS=clamp(.801+.102*stains-.523*damp-.108*hem,.128,.961);
}
