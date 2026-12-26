shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
// Honed terrazzo with an occasional brass divider. Adjacent floor slabs
// sample the same object-space pattern through the open atrium.
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 p;
varying vec3 axis;
void vertex(){
	p=VERTEX;
	axis=NORMAL;
}
float hash21(vec2 q) {
	vec3 v=fract(q.xyx*vec3(.1117,.1591,.1467));
	v+=dot(v,v.yzx+33.31);
	return fract((v.x+v.y)*v.z);
}
float line(float x,float r){
	float a=max(.0001,fwidth(x));
	return (1.0-smoothstep(max(.0,r-a),r+a,abs(x)))*min(1.0,1.48*r/a);
}
void fragment(){
	vec2 uv=p.xz + vec2(.6,.21);
	vec2 q=uv/1.16;
	vec2 d=abs(fract(q+0.5)-0.5);
	float grout=line(min(d.x,d.y),.0026);
	float edge=line(min(d.x,d.y),.005);
	float radius=length(p.xz-vec2(1.261,2.297));
	float ring=max(line(radius-2.838,.017),line(radius-2.69,.009));
	float frame=max(line(abs(p.x)-6.721,.026),line(abs(p.x)-7.018,.009));
	float strip=max(ring,frame);
	vec3 sample_a=texture(stone,uv*.21).rgb;
	vec3 grain_a=texture(stone,uv*1.873).rgb;
	vec3 chips=texture(grain,uv*1.936).rgb;
	float age=hash21(floor(q));
	float finish=.873+.184*age+.28*dot(sample_a,vec3(.28,.61,.11));
	vec3 granite=vec3(.588,.53,.438)*finish;
	granite+=.167*(grain_a-vec3(.215));
	granite*=.937+.143*chips.g;
	float band=smoothstep(6.73,6.74,abs(p.x))-smoothstep(7.005,7.01,abs(p.x));
	granite=mix(granite,vec3(.185,.179,.173),.72*band);
	granite*=1.+.112*edge-.47*grout;
	ALBEDO=mix(granite,vec3(.588,.357,.117),strip);
	METALLIC=.032+.56*strip;
	ROUGHNESS=clamp(.309+.125*chips.g+.22*grout-.142*strip,.192,.74);
	SPECULAR=.371;
	// A faint footprint of the lit cove in the polished surface. These are
	// view-dependent highlights, distinct from the actual metal inlays.
	vec3 ray=normalize((INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz);
	float projection=clamp(4.14/max(.09,ray.y),0.,12.);
	vec2 roof=p.xz+vec2(ray.z,-ray.x)*projection;
	float reflection=exp(-4.*abs(abs(roof.x)-7.19))*(1.-smoothstep(12.,14.,abs(roof.y)));
	float fixture=exp(-3.*abs(length(roof-vec2(1.26,2.3))-2.142));
	EMISSION=vec3(.067,.045,.021)*(reflection+.49*fixture)*max(0.,axis.y)*(1.-grout);
}
