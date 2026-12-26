shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform float wet=0.;
varying float blush;
void vertex(){
	float id=float(INSTANCE_ID);
	float seed=fract(sin(id*4.792)*912.7);
	float k=fract(sin(id*11.294)*347.68);
	float duration=7.21+seed*5.274;
	float u=fract(TIME/duration+k);
	float turn=u*18.317+k*4.14;
	float path=smoothstep(.0,.743,u);
	float life=smoothstep(.0,.073,u)*(1.-smoothstep(.917,1.,u));
	float tumble=sin(turn*1.493+seed)*1.063*(1.-smoothstep(.676,.765,u));
	vec3 petal=VERTEX*life;
	mat2 spin=mat2(vec2(cos(tumble),sin(tumble)),vec2(-sin(tumble),cos(tumble)));
	petal.yz=spin*petal.yz;
	vec3 wp=MODEL_MATRIX[3].xyz;
	wp.y=mix(wp.y,.045+seed*.008,path);
	wp.x+=path*(.981+1.387*seed)+(.492+.413*k)*sin(turn*.62)*sin(path*3.14159);
	wp.z+=sin(path*6.137+k*9.331)*(.315+.384*seed);
	NORMAL.yz=spin*NORMAL.yz;
	VERTEX=petal+(inverse(MODEL_MATRIX)*vec4(wp,1.)).xyz;
	blush=seed;
}
void fragment(){
	ALBEDO=mix(vec3(.969,.799,.707),vec3(.891,.461,.413),blush)*(.934-.122*wet);
	ROUGHNESS=.721-wet*.23;
	BACKLIGHT=vec3(.21,.17,.136);
}
