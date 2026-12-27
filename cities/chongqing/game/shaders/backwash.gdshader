shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,blend_mix;
uniform float dim=0.;
uniform float seed=0.;
float hash(vec2 v){
	vec3 q=fract(v.xyx*vec3(.11369,.1031,.13787));
	q+=dot(q,q.yzx+27.21);
	return fract((q.x+q.z)*q.y);
}
float noise(vec2 v){
	vec2 a=floor(v),b=fract(v);b=b*b*(3.-2.*b);
	return mix(mix(hash(a),hash(a+vec2(1.,0.)),b.x),mix(hash(a+vec2(0.,1.)),hash(a+vec2(1.)),b.x),b.y);
}
void fragment(){
	float along=UV.y;
	float side=abs(UV.x-.5)*2.;
	float d=distance(CAMERA_POSITION_WORLD,(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz);
	float live=1.-smoothstep(890.,1520.,d);
	float t=TIME*.063+seed;
	float n=noise(vec2(side*21.,(along-t)*49.));
	float swish=noise(vec2(side*7.,(along-t*.68)*16.));
	float cut=(n+swish-.94)*.069;
	float v=abs(side-.104-along*.729+cut);
	float wave=exp(-v*max(13.,88.-along*114.));
	float froth=exp(-abs(side-.143+cut*.45)*33.)*(1.-smoothstep(.1,.61,along));
	float screw=(1.-smoothstep(.02,.18,side))*(1.-smoothstep(.42,.92,along))*smoothstep(.354,.44,along);
	float mask=(wave+froth)*smoothstep(.0,.098,along)+screw*.884;
	ALBEDO=mix(vec3(.735,.904,.88),vec3(.217,.36,.47),dim);
	ALPHA=clamp(live*mask*(.1+.3*n+.45*swish)*(1.-smoothstep(.1,.879,along)),.0,.84);
}
