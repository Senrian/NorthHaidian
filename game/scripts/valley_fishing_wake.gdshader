shader_type spatial;
render_mode cull_disabled,depth_draw_never;
uniform float age=0.;
uniform float power=1.;

void fragment(){
	vec2 p=UV*2.-1.;
	float l=length(p);
	float angle=atan(p.y,p.x+.0001);
	float wave=sin(angle*7.+age*3.)+.53*sin(angle*13.-age*4.55)+.32*sin(angle*27.+age*7.);
	float r=l+.013*wave;
	float aa=max(.005,fwidth(r)*.75);
	float width=.024+.042*(1.-smoothstep(.15,.52,age));
	float glint=.0;
	float shadow=.0;
	for(int i=0;i<3;i++){
		float n=float(i);
		float u=r-.884+n*(.195+.136*age);
		float broken=.61+.23*sin(11.*angle+n*3.1+age*6.)+.21*cos(7.*angle-age*5.1+n*1.93);
		glint+=(1.-smoothstep(.003,width+aa,abs(u)))*broken*(1.-n*.207);
		shadow+=(1.-smoothstep(.008,width+aa,abs(u+.031)))*.43;
	}
	float foam=sin(p.y*61.+age*9.1+cos(p.x*34.))*sin(p.x*55.-age*6.2+sin(p.y*23.));
	foam=smoothstep(.26,.742,foam)*(1.-smoothstep(.254,.843,r))*(1.-smoothstep(.165,.669,age));
	foam*=smoothstep(.66,1.62,power);
	glint+=foam*.73;
	ALBEDO=mix(vec3(.036,.102,.094),vec3(.64,.81,.841),smoothstep(.018,.319,glint));
	EMISSION=vec3(.29,.341,.356)*glint;
	ROUGHNESS=.174;
	SPECULAR=.73;
	ALPHA=clamp(glint+shadow,.0,1.)*(1.-smoothstep(.12,1.27,age))*.834;
}
