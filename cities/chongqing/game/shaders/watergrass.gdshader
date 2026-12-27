shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D sprig : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D shape : filter_linear_mipmap;
uniform float dawn;
uniform float base;
uniform float height=1.;
uniform float amplitude=.06;
uniform float view_limit=40.;
varying float up;
varying float vigor;
varying float fade;
void vertex(){
	vec3 origin=MODEL_MATRIX[3].xyz;
	vec2 dir=vec2(.81,.45);
	float t=TIME+dot(origin.xz,dir)*.33;
	float gust=sin(t*1.1)+.6*sin(t*.81+origin.z*.77)+.3*cos(t*2.19+origin.x);
	float h=clamp((VERTEX.y-base)/height,0.,1.);
	up=h;
	VERTEX.xz+=dir*height*amplitude*gust*h*h;
	vigor=.79+.19*cos(origin.x*3.16+origin.z*.931);
	fade=1.-smoothstep(view_limit*.72,view_limit,distance(origin,CAMERA_POSITION_WORLD));
}
void fragment(){
	float a=texture(shape,UV).r;
	if(a*fade<.397)discard;
	vec3 col=texture(sprig,UV).rgb;
	ALBEDO=col*mix(vec3(.48,.56,.48),vec3(1.41,1.37,1.1),up)*vigor;
	NORMAL=normalize(mix(NORMAL*(FRONT_FACING?1.:-1.),mat3(VIEW_MATRIX)*vec3(.0,1.,.0),.61));
	BACKLIGHT=col*.43;
	ROUGHNESS=.81;
}
