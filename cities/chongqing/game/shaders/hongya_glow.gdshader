shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float night=0.;
varying flat vec4 style;
varying vec3 tr;

float h(vec2 p) {
	vec3 t=fract(p.xyx*vec3(.1031,.1177,.1955));
	t+=dot(t,t.yzx+23.7);
	return fract((t.x+t.y)*t.z);
}
float noise(vec2 p) {
	vec2 q=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(h(q),h(q+vec2(1,0)),f.x),mix(h(q+vec2(0,1)),h(q+vec2(1,1)),f.x),f.y);
}
void vertex() {
	style=INSTANCE_CUSTOM;
	tr=COLOR.rgb;
	vec3 origin=(VIEW_MATRIX*MODEL_MATRIX[3]).xyz;
	vec3 scale=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),1.);
	MODELVIEW_MATRIX=mat4(vec4(scale.x,0.,0.,0.),vec4(0.,scale.y,0.,0.),vec4(0.,0.,scale.z,0.),vec4(origin,1.));
	if(style.x<.5) VERTEX.z=.21*min(scale.x,scale.y);
}
void fragment() {
	vec2 uv=UV*2.-1.;
	float d=length(uv);
	float a=0.;
	if(style.x<.5) {
		float glow=pow(max(1.-d,0.),3.)+exp(-d*d*26.)*.36;
		a=glow*night*style.w;
	} else if(style.x<1.5) {
		vec2 q=vec2(uv.x*1.65,uv.y+TIME*.92+style.y*6.);
		float swirl=noise(q*1.7);
		float steam=noise(q*2.3+swirl*1.3);
		float spine=uv.x+.35*sin(q.y*3.+style.y*17.)*(1.-UV.y);
		float profile=1.-smoothstep(.08,.9-.61*UV.y,abs(spine));
		a=profile*steam*style.w*smoothstep(0.,.73,UV.y)*(1.-smoothstep(.82,1.,UV.y));
	} else {
		vec2 q=uv*vec2(2.6,1.5)+vec2(TIME*.18+style.y*15.,TIME*.53);
		float haze=noise(q*1.4+noise(q*2.9))*.67+noise(q*4.)*.22;
		a=(1.-smoothstep(.02,1.,d))*style.w*haze;
	}
	ALBEDO=tr;
	ALPHA=a;
}
