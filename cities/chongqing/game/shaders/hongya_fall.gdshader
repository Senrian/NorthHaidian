shader_type spatial;
render_mode cull_disabled,blend_mix,depth_draw_never,specular_schlick_ggx;
uniform float night=0.;
varying float phase;
float hash(vec2 p) {
	vec3 v=fract(vec3(p.xyx)*vec3(.103,.343,.113));
	v+=dot(v,v.yzx+19.19);
	return fract((v.x+v.y)*v.z);
}
float noise(vec2 p) {
	vec2 a=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(a),hash(a+vec2(1,0)),f.x),mix(hash(a+vec2(0,1)),hash(a+vec2(1,1)),f.x),f.y);
}
void vertex() {
	phase=COLOR.r*19.;
	float arc=UV.y*3.-TIME;
	VERTEX.z+=.068*sin(arc*5.+phase+UV.x*11.)*sin(arc*3.2+UV.x*18.);
	VERTEX.x+=.045*cos(arc*7.+phase*.7+UV.x*14.)*UV.y;
}
void fragment() {
	float span=max(1.,COLOR.g*8.);
	float drop=max(.32,COLOR.b);
	float t=UV.y*drop*2.53-TIME;
	float x=UV.x*span+phase;
	float turbulence=noise(vec2(x*1.1,t*2.43));
	float lateral=noise(vec2(x*3.6,t*3.4));
	float wave=x+(.11*turbulence+.061*lateral)*(.41+UV.y);
	float veins=noise(vec2(wave*17.,t*5.));
	float spray=noise(vec2(wave*33.,t*13.));
	float ribbons=noise(vec2(wave*4.2,t*1.55));
	float edge=smoothstep(.0,.16,min(UV.x,1.-UV.x)+.063*(spray-.5));
	float foam=clamp(.36*ribbons+.46*veins+.21*spray+.27*UV.y*UV.y,0.,1.);
	float opacity=clamp((foam*.9+.14)*edge,0.,.94);
	vec3 c=mix(vec3(.14,.44,.49),vec3(.91,.95,.94),foam);
	ALBEDO=c;
	ROUGHNESS=.25;
	SPECULAR=.69;
	EMISSION=c*mix(vec3(.13),vec3(.41,.86,1.29),night)*(.78+.44*spray);
	ALPHA=opacity;
}
