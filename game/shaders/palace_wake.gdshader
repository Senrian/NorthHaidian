shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float speed : hint_range(0.,1.) = 0.;
uniform sampler2D ripples : repeat_enable, filter_linear_mipmap;
varying float wake;
void vertex(){
	float t=1.-UV.y;
	float x=abs(UV.x-.5)*2.;
	float curve=.116+.47*t;
	wake=smoothstep(.0,.166,t)*(1.-smoothstep(.42,1.,t))*(1.-smoothstep(.016,.208,abs(x-curve)));
	VERTEX.y+=sin(TIME*2.+UV.x*11.)*.003;
}
void fragment(){
	vec2 st=vec2(abs(UV.x-.5)*13.+UV.y*7.,UV.y*12.+TIME*1.91);
	float v=texture(ripples,st*.315).r*.65+texture(ripples,st*.79-TIME*.157).r*.35;
	float flecks=smoothstep(.293,.708,v);
	ALBEDO=mix(vec3(.134,.278,.235),vec3(.806,.915,.946),flecks);
	ALPHA=wake*speed*flecks*.78;
	ROUGHNESS=.686;
}
