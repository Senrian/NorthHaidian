shader_type spatial;
uniform float dark=0.;
varying vec3 ws;
varying vec3 direction;

void vertex() {
	ws=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	direction=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

float strip(float x,float w,float aa) {
	return (1.-smoothstep(max(w-aa,.0),w+aa,abs(x)))*min(1.,1.68*w/aa);
}
float joint(float x,float period) {
	return (fract(x/period+.5)-.5)*period;
}
float rand(vec2 p) {
	vec3 t=fract(p.xyx*vec3(.1031,.1030,.0973));
	t+=dot(t,t.yzx+33.33);
	return fract((t.x+t.y)*t.z);
}

void fragment() {
	// Traditional lattice in front of recessed, variably lit paper blinds.
	vec3 eye=normalize(CAMERA_POSITION_WORLD-ws);
	vec3 axis=vec3(direction.z,0.,-direction.x);
	float view=max(.01,dot(eye,direction));
	vec2 shift=vec2(dot(axis,eye),eye.y)*min(1.,.19/view);
	vec2 aa=max(fwidth(UV)*.53,vec2(.0005));
	float width=UV2.x;
	float span=width/max(1.,round(width/.724));
	float h=UV2.y;
	vec2 p=vec2(UV.x,UV.y-h*.5);
	float x=joint(p.x,span);
	float frame=strip(x,.042,aa.x);
	float sill=strip(abs(p.y)-h*.5,.063,aa.y);
	float trim=strip(abs(p.y)-h*.5+.302,.031,aa.y);
	float motif=strip(joint(p.x,span*.25),.014,aa.x);
	float lozenge=strip(joint(abs(p.x-span*.5)+abs(p.y),span*.4),.016,aa.x+aa.y);
	lozenge=max(lozenge,strip(joint(abs(p.x-span*.5)-abs(p.y),span*.4),.016,aa.x+aa.y));
	float brace=strip(joint(p.y,.41),.014,aa.y);
	float outer=step(h*.5-.302,abs(p.y));
	float filigree=mix(max(brace,motif),max(motif,lozenge),outer);
	int kind=int(floor(COLOR.a*255.+.5));
	if(kind==1)filigree=mix(lozenge,max(brace,motif),outer);
	if(kind==2)filigree=max(trim,mix(.0,motif,outer));
	vec3 wood=pow(COLOR.rgb,vec3(2.2));
	vec2 panel=vec2(floor(p.x/(span*2.)),floor(ws.z+ws.x-p.x*axis.x-p.x*axis.z+.5)+floor(ws.y-p.y+.5));
	float r=rand(panel);
	float heat=rand(panel+2.);
	float on=smoothstep(.20,.32,r);
	float shadow=.36+.64*smoothstep(.0,.28,abs(joint(p.x-shift.x-span,span*2.)));
	float lit=on*(.39+.61*heat)*shadow;
	float sheen=.14+.23*pow(1.-min(view,1.),3.);
	vec3 shade=mix(vec3(.052,.067,.074),vec3(.42,.268,.132),on);
	vec3 grout=wood*(.87+.22*sill+.33*trim);
	float seam=max(max(frame,sill),max(trim,filigree));
	vec3 glass=shade*(.67+.33*shadow)+sheen*vec3(.16,.21,.27)*(1.-dark);
	ALBEDO=mix(glass,grout,seam);
	ROUGHNESS=mix(.27,.58,seam);
	vec3 glow=mix(vec3(1.18,.41,.066),vec3(.93,.66,.29),heat);
	EMISSION=mix(glow,grout*.14,seam)*(.106+dark*1.28)*lit+.018*grout;
}
