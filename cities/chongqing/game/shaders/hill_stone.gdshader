shader_type spatial;
render_mode cull_disabled;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D green : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float night=0.;
uniform float wet=.0;
varying vec3 p;
varying vec3 up;

void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	up=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

void fragment(){
	vec3 n=abs(up);
	vec2 ground=p.xz;
	vec2 upright=n.x>n.z ? p.zy : p.xy;
	vec2 plane=mix(upright,ground,step(.75,n.y));
	vec3 a=texture(stone,plane*.553).rgb;
	vec3 b=texture(stain,plane*vec2(.38,.49)).rgb;
	vec3 plant=texture(green,plane*.216).rgb;
	float t=dot(a,vec3(.36,.48,.16));
	float g=dot(b,vec3(.31,.57,.12));
	vec2 edges=abs(UV-.5);
	vec2 spread=max(fwidth(UV),vec2(.0001));
	float weather=clamp(.53-.61*t+.86*plant.g-.12*g,.0,1.);
	vec2 worn=smoothstep(vec2(.488)-spread*.72,vec2(.495)+spread*.81,edges+vec2(.042,.091)*(weather-.48));
	float bed=max(worn.x,worn.y);
	float rim=pow(max(.0,1.-n.y),1.5);
	float moss=smoothstep(.45,.76,weather+.036*rim+.25*pow(max(0.,UV2.x),3.));
	vec3 paving=COLOR.rgb*(.46+1.73*t+2.23*g);
	vec3 tint=mix(paving,vec3(.039,.059,.016)+.89*plant,.728*moss);
	tint*=1.-.64*bed-.13*rim;
	if(!FRONT_FACING)NORMAL=-NORMAL;
	ALBEDO=tint;
	SPECULAR=.29;
	ROUGHNESS=.72-.47*wet-.05*(1.-UV2.x);
	EMISSION=tint*night*vec3(.204,.138,.092);
}
