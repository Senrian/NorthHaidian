shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float flow=0.;
uniform float twilight=0.;
uniform vec3 sunshine=vec3(0.,1.,0.);
uniform float warmth=1.;
uniform float dust=0.;
varying vec3 glow;
varying float pulse;
varying float evening;
varying float edge;

void vertex(){
	vec3 origin=MODEL_MATRIX[3].xyz;
	float seed=INSTANCE_CUSTOM.x;
	float delay=INSTANCE_CUSTOM.y;
	float flight=INSTANCE_CUSTOM.z;
	float live=flow*(.657+.435*flight)+seed*241.;
	evening=INSTANCE_CUSTOM.w;
	// Paths are anchored over specific herb beds, not to the viewer.
	vec3 flutter=vec3(.435*sin(live*1.077)+.195*cos(live*1.921),
		.175*sin(live*1.77)+.046*cos(live*4.11+delay),
		.327*cos(live*1.03)+.208*sin(.664*live));
	origin+=flutter*mix(.65,1.22,flight);
	if(evening<.5){
		origin+=vec3(1.431*sin(live*.182)+.413*sin(live*.932),
			.545*sin(live*.333),.971*cos(live*.248));
	}
	vec3 ray=origin-CAMERA_POSITION_WORLD;
	float dist=length(ray);
	float near=smoothstep(.58,1.88,dist)*(1.-smoothstep(14.,25.4,dist));
	float t=fract(live*(.21+.09*delay)+seed);
	float flash=(smoothstep(.109,.213,t)-smoothstep(.232,.417,t))+
		.52*(smoothstep(.454,.489,t)-smoothstep(.538,.655,t))*smoothstep(.2,.93,seed);
	float radius;
	if(evening>.5){
		pulse=near*twilight*flash*(.63+.37*flight);
		glow=mix(vec3(1.29,2.81,.141),vec3(2.26,2.79,.36),seed);
		radius=.047+.00186*dist;
		edge=clamp(.048+.0023*dist,.052,.101);
	}else{
		float gold=pow(max(0.,dot(normalize(ray),sunshine)),8.);
		pulse=near*dust*(.071+.979*gold)*(.457+.507*max(0.,sin(live+seed)));
		glow=mix(vec3(.94,.829,.705),vec3(1.49,.938,.425),warmth);
		radius=.005+dist*.00087;
		edge=.183;
	}
	vec4 eye=VIEW_MATRIX*vec4(origin,1.);
	eye.xy+=VERTEX.xy*radius*2.;
	POSITION=PROJECTION_MATRIX*eye;
}
void fragment(){
	float r=length(UV-.5)*2.;
	float core=1.-smoothstep(.0,edge,r);
	float halo=exp(-5.44*r)*(1.-smoothstep(.71,1.,r));
	ALBEDO=glow;
	ALPHA=pulse*min(1.,core+halo*(evening>.5?.419:.777));
}