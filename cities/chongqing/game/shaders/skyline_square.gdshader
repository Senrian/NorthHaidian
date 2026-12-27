shader_type spatial;
uniform sampler2D paving : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grains : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float dark=0.;
varying vec3 p;

void vertex() {
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float rand_2(vec2 a) {
	vec3 b=fract(vec3(a.x,a.y,a.y)*vec3(.1293,.1011,.1197));
	b+=dot(b,b.yzx+32.86);
	return fract(b.z*(b.x+b.y));
}
float stripe(float x,float half_width,float aa) {
	return (1.-smoothstep(max(0.,half_width-aa),half_width+aa,abs(x)))*min(1.,1.65*half_width/max(aa,.0008));
}

void fragment() {
	int mode=int(floor(COLOR.a*255.+.5));
	vec2 a=UV-.5*UV2;
	vec2 wall=UV2*.5-abs(a);
	vec2 tile=vec2(1.24,.66);
	vec2 g=p.xz;
	vec3 stone=texture(paving,g*.234).rgb;
	vec2 grain=texture(grains,g*.162).rg*2.-1.;
	float age=clamp(.62+dot(stone,vec3(.48)),.52,1.2);
	vec3 c=vec3(.343,.335,.307);
	vec3 glow=vec3(0.);
	float rough=.46;
	vec2 pix=max(vec2(.0009),fwidth(g)*.65);
	float grooves=0.;
	if(mode==0) {
		// The large compass pavement is inlaid, including the thin brass
		// fillets and the interrupted dark stone courses.
		float r=length(a);
		float edge=max(.001,fwidth(r)*.61);
		float phi=atan(a.y,a.x+.00001);
		float frame=abs(fract((r-10.)/4.8+.5)-.5)*4.8;
		float axes=min(abs(a.x),abs(a.y));
		float ring=stripe(frame,.31,edge)*(1.-smoothstep(26.,29.,r));
		float spoke=stripe(sin(phi*16.)*r*.0625,.035,edge)*(1.-smoothstep(26.,29.,r));
		float outer=max(stripe(axes-8.5,.4,edge),stripe(axes-10.,.18,edge))*smoothstep(24.,28.,r);
		c=mix(vec3(.35,.343,.311),vec3(.273,.248,.22),smoothstep(11.,25.,r));
		c=mix(c,vec3(.078,.097,.108),max(max(ring,spoke),outer));
		float brass=stripe(frame-.31,.034,edge)*(1.-smoothstep(26.,29.,r));
		glow=vec3(1.,.55,.17)*dark*(brass*.24+.20*exp(-max(0.,r-8.8)*.31));
		c=mix(c,vec3(.54,.321,.115),brass);
		glow+=dark*vec3(.043,.027,.016);
		vec2 lamps=vec2(abs(a.x)-13.,abs(a.y)-19.);
		glow+=dark*vec3(.22,.092,.026)*exp(-length(lamps)*.35);
		rough=.34;
	} else if(mode==1 || mode==2) {
		float band=abs(fract((UV.x+.4)/8.22)-.5)*8.22;
		float diag=abs(fract((UV.x+UV.y*.56)/8.)-.5)*8.;
		float line=mode==1 ? diag : band;
		float aa=max(pix.x,pix.y);
		c=mode==1 ? vec3(.35,.344,.315) : vec3(.221,.241,.253);
		c=mix(c,vec3(.087,.118,.14),max(stripe(line,.32,aa),stripe(wall.y-.56,.39,aa)));
		glow=dark*(mode==1 ? vec3(.83,.48,.22) : vec3(.45,.74,.92))*(.034+.55*stripe(line-.32,.047,aa));
	} else if(mode==3) {
		float side=wall.y;
		float aa=max(.001,fwidth(side)*.67);
		c=vec3(.053,.057,.06)*(.71+.7*age);
		float dash=stripe(abs(a.y)-3.26,.058,aa)*stripe(abs(fract(a.x/7.)-.5),.29,pix.x*.1);
		c=mix(c,vec3(.57),max(stripe(side-.4,.081,aa),dash));
		c=mix(c,vec3(.92,.58,.19),stripe(abs(a.y)-.14,.055,aa));
		rough=.68;
	} else {
		float d=abs(a.y);
		float px=max(.001,fwidth(d)*.63);
		float kerb=stripe(wall.y-.53,.34,px);
		float runner=stripe(d-8.5,.36,px);
		c=mix(vec3(.289,.285,.273),vec3(.091,.115,.132),max(kerb,runner));
		glow=dark*vec3(.061,.038,.019);
	}
	if(mode!=3) {
		vec2 q=g/tile;
		vec2 id=floor(q);
		vec2 joint=abs(fract(q+.5)-.5)*tile;
		grooves=max(stripe(joint.x,.006,pix.x),stripe(joint.y,.006,pix.y));
		c*=.81+.27*rand_2(id);
		c*=1.-.53*grooves;
	}
	vec3 bent=normalize(vec3(grain.x*.068,1.,grain.y*.068));
	NORMAL=normalize(mat3(VIEW_MATRIX)*bent);
	ALBEDO=c*age;
	ROUGHNESS=clamp(rough+.135*(age-.79)+.16*grooves,.23,.89);
	EMISSION=glow*age;
}
