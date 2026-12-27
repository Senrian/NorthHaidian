shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;
uniform float density=1.;
uniform float twilight=0.;
varying float glint;
void vertex(){
	vec3 anchor=CAMERA_POSITION_WORLD;
	float speed=mix(13.7,18.3,INSTANCE_CUSTOM.x);
	// Wrap around the eye, with each droplet retaining its own world-space phase.
	float t=TIME*speed;
	vec3 phase=vec3(INSTANCE_CUSTOM.y*25.,INSTANCE_CUSTOM.w*18.,INSTANCE_CUSTOM.z*25.);
	vec3 extent=vec3(25.,18.,25.);
	vec3 p=mod(phase+vec3(.129,-1.,.02)*t-anchor+extent*.5,extent)-extent*.5+anchor;
	vec3 view=(VIEW_MATRIX*vec4(p,1.)).xyz;
	float d=length(view);
	vec3 slope=mat3(VIEW_MATRIX)*vec3(-.128,1.,-.022);
	float width=.0031+.00072*d;
	float tr=INSTANCE_CUSTOM.z;
	VERTEX=vec3(view.x+VERTEX.x*width,view.y,view.z)+slope*VERTEX.y*(.144+tr*.18);
	POSITION=PROJECTION_MATRIX*vec4(VERTEX,1.);
	glint=(.046+tr*.137)*(1.-smoothstep(7.,12.4,d))*(1.-smoothstep(7.5,9.,abs(p.y-anchor.y)))*smoothstep(.711,2.,d);
}
void fragment(){
	float a=sin(UV.y*PI)*smoothstep(0.,.38,min(UV.x,1.-UV.x));
	ALBEDO=mix(vec3(.89,.936,.997),vec3(.57,.714,.95),twilight);
	ALPHA=glint*a*density;
}
