shader_type spatial;
render_mode cull_disabled;
uniform vec3 pigment : source_color;
uniform float depth=.26;
uniform int family=0;
uniform float wiggle=0.;
uniform float beat=0.;
uniform float effort=.5;
uniform float markings=.0;
varying vec3 rest;

// Local rest coordinates let the pattern travel with the fish. The vertebral
// wave starts at the shoulders. Turn the tail into the wave as it passes.
vec3 swim(vec3 p) {
	float along=clamp((p.x+.38)/.89,0.,1.);
	float amp=(.018+.108*effort)*along*along;
	float wave=wiggle-8.25*p.x;
	float slope=amp*(sin(wave)*2./(.89*max(along,.001))-8.25*cos(wave));
	vec3 q=p;
	q.z+=amp*sin(wave);
	q.x-=slope*p.z+amp*.14*effort;
	q.y+=amp*(.38*cos(wave*.92)+.18*sin(wiggle*.73-4.*p.x));
	return q;
}

void vertex(){
	rest=VERTEX;
	float part=UV2.x;
	vec3 p=VERTEX;
	float breath=.5+.5*sin(beat*7.8+.19*sin(beat*4.5));
	float mouth=1.-smoothstep(-.5,-.435,p.x);
	float jaw=mouth*(1.-smoothstep(-.15,.14,UV2.y));
	if(part<2.5)p.y-=jaw*breath*.009;
	if(part>.5 && part<1.5)p.z+=sign(p.z)*breath*.006*UV.x*UV.x*sin(UV.y*3.14159);
	if(part>4.5){
		float f=UV.x*UV.x*sin(wiggle*.67-UV.y*4.+2.4*part);
		p.z+=f*(.006+.009*effort);
		if(part>6.5)p.y+=f*.015;
	}
	VERTEX=swim(p);
	vec3 dx=(swim(p+vec3(.001,0.,0.))-VERTEX)*1000.;
	vec3 dz=(swim(p+vec3(0.,0.,.001))-VERTEX)*1000.;
	NORMAL=normalize(cross(vec3(0.,1.,0.),dz)*NORMAL.x + cross(dz,dx)*NORMAL.y + cross(dx,vec3(0.,1.,0.))*NORMAL.z);
}

float cell(vec2 x) {
	vec3 p=fract(vec3(x.xyx)*vec3(.1031,.1030,.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}

void fragment(){
	int k=int(UV2.x+.5);
	float x=rest.x;
	float y=UV2.y;
	float v=rest.y/depth;
	float u=UV.x;
	vec3 ivory=vec3(.783,.763,.625);
	float belly=1.-smoothstep(-.82,-.21,y);
	float back=smoothstep(.084,.95,y);
	float head=1.-smoothstep(-.308,-.236,x);
	float border=x+.285-.046*(1.-y*y);
	float pattern=sin(42.*x+markings+1.7*sin(8.5*v))+cos(16.*v-5.8*x)+sin(38.9*v+9.*x);
	float pearl=.5+.5*sin(v*19.+x*3.21+markings);
	vec3 c=mix(pigment,ivory,belly);
	c=mix(c,pigment*vec3(.105,.134,.111),back);
	c*=1.-head*.23;
	c+=vec3(.034,.06,.066)*pearl*(1.-back);
	if(family==2){
		c=mix(ivory,vec3(.907,.083,.014),smoothstep(-.1,.22,pattern));
		c=mix(c,vec3(.035,.026,.019),smoothstep(1.64,1.85,-pattern));
		c*=1.-.42*back;
	}else if(family==8){
		float band=sin(39.*x+1.92*y+sin(7.*y))+sin(32.*x-7.*y);
		c*=1.-.76*smoothstep(.18,.41,band+.58*pattern);
	}else if(family==3 || family==4){
		float bars=smoothstep(.14,.72,sin(x*78.+v*2.69+.21*pattern));
		float stripe=smoothstep(-.546,-.28,y)*(1.-smoothstep(-.26,.338,y));
		c=mix(c,vec3(.77,.186,.098),.73*stripe);
		c=mix(c,vec3(.019,.142,.184),.78*bars*(1.-belly)*(1.-head));
	}else if(family==5){
		c*=.88+.31*pattern;
	}else if(family==6){
		c=mix(c,vec3(.039,.093,.119),.66*smoothstep(.14,.43,y));
	}else if(family==0 || family==1){
		c*=mix(vec3(1.066,.987,.785),vec3(.712,.836,.874),smoothstep(-.195,.57,y));
	}
	float glint=.0;
	float border_dark=.0;
	float gloss=.282;
	float metal=.174;
	float coat=.28;
	vec3 shine=vec3(0.);
	if(k==0){
		// Overlapping rows of convex cycloid scales. An inset dark rim
		// and neighbouring light crescent make each scale catch the light.
		float spacing=(family==6 || family==4 || family==3) ? 31. : 25.;
		if(family==7 || family==0)spacing=21.;
		vec2 units=vec2(x,rest.y-.013*sin(6.59*x+1.832));
		vec2 st=units*vec2(spacing,spacing*1.612);
		st.x+=.113*sin(st.y*.731)+.028*sin(st.x*2.14+st.y*2.76);
		st.y+=.067*cos(st.x*.892+st.y*.941);
		float aa=max(.012,.28*max(fwidth(st.x),fwidth(st.y)));
		// Each tapered edge continues into the following row. Evaluate the
		// upper and lower arcs together to preserve the overlapping corners.
		float row=floor(st.y);
		float f=fract(st.y);
		float offset=st.x+mod(row,2.)*.5;
		float a0=offset+.50*f*f;
		float a1=offset+.50*(1.-f)*(1.-f)+.5;
		float l=fract(a0+.5)-.5;
		float r=fract(a1+.5)-.5;
		float scallop=abs(l)<abs(r)?l:r;
		vec2 tile=vec2(floor(a0)+floor(a1),row);
		float facet=cell(tile+markings);
		float ridge=smoothstep(-.018,.042,border)*(1.-smoothstep(.211,.318,x));
		ridge*=(1.-smoothstep(.16,.407,aa))*(1.-smoothstep(.67,.992,abs(y)));
		if(family==5)ridge*=.032;
		border_dark=(1.-smoothstep(.002,.044+aa,abs(scallop)))*ridge;
		glint=(1.-smoothstep(.0,.037+aa,abs(scallop+.073)))*ridge;
		float lat=abs(y+.019+.049*cos(7.*x));
		float seam=(1.-smoothstep(.007,.048,lat))*ridge;
		float pores=seam*(1.-smoothstep(.017,.096,abs(scallop)));
		c*=1.-.238*border_dark+ridge*.256*(facet-.5)-.381*pores-.136*seam;
		c+=vec3(.116,.123,.128)*glint*facet;
		c+=ridge*vec3(.054,.072,.08)*(1.-smoothstep(.028,.26,lat));
		gloss-=.073*glint+.081*ridge*facet;
		// Fine changes in wet surface orientation break up the hard ribbon
		// of reflected sky along the shoulder.
		float lift=(glint-border_dark)*(.047+.032*facet);
		NORMAL=normalize(NORMAL+vec3(lift,lift*(abs(l)<abs(r)?f:f-1.),.0));
		vec3 plane=normalize(vec3(.37,.79,.49));
		float wet=pow(max(.0,dot(NORMAL,plane)),13.);
		shine+=vec3(.226,.258,.27)*wet*(.27+ridge*facet);
		if(family==8){
			vec2 dots=fract(st*.63)-.5;
			c*=1.-.74*(1.-smoothstep(.093,.163,length(dots)))*ridge;
		}
	}else if(k==1){
		float notch=sin(UV.y*3.14159);
		float rim=smoothstep(.849,.976,u)*notch*(.94-.47*UV.y);
		float edge=(1.-smoothstep(.008,.068,abs(u-.806)))*notch;
		c+=vec3(.124,.105,.058)*notch*(.7+.3*sin(UV.y*27.+u*3.));
		c=mix(c,vec3(.027,.012,.01),rim);
		c*=1.-.207*(1.-smoothstep(.009,.036,abs(u-.511-.19*y)))*notch;
		c+=edge*vec3(.289,.311,.28)+vec3(.013,.019,.021)*sin(u*19.+y*6.);
		gloss=.212+.17*rim;
	}else if(k==2){
		float line=abs(UV.y-.475);
		float groove=1.-smoothstep(.045,.192,line);
		vec3 flesh=mix(vec3(.43,.273,.142),vec3(.698,.55,.413),UV.y);
		c=mix(c,flesh,(1.-smoothstep(.256,.532,line))*(1.-u*.64));
		c=mix(c,vec3(.035,.015,.009),groove);
		gloss=.18;
	}else if(k==3 || k==4){
		float r=length(UV);
		float pupil=1.-smoothstep(.458,.563,length(UV+vec2(.105,.017)));
		float ray=sin(atan(UV.y,UV.x+.00001)*28.);
		vec3 iris=mix(vec3(.373,.237,.084),vec3(.703,.604,.391),.5-.5*UV.y+.14*ray);
		c=mix(vec3(.032,.024,.011),iris,smoothstep(.35,.49,r)*(1.-smoothstep(.71,.928,r)));
		c*=1.-.34*smoothstep(.12,.837,UV.y);
		c=mix(c,vec3(.003,.005,.008),pupil);
		float glimmer=1.-smoothstep(.067,.148,length(UV-vec2(-.283,.316)));
		glimmer+=.46*(1.-smoothstep(.036,.084,length(UV-vec2(.092,.41))));
		shine=vec3(.977,1.,1.08)*glimmer+vec3(.112,.161,.19)*pow(max(.0,UV.y),2.);
		gloss=.132;
		coat=.61;
		if(k==4){
			c=mix(vec3(.019,.013,.011),pigment,smoothstep(.37,.969,r));
			shine=vec3(0.);
		}
	}else if(k==10){
		c=mix(vec3(.31,.171,.078),ivory,UV.x*.84);
	}else{
		float rays=k==5 || (k==6 && (family==0 || family==2 || family==7 || family==8)) ? 18. : 11.;
		float count=UV.y*rays+.052*sin(UV.y*46.+u*5.);
		float split=smoothstep(.39,.82,u);
		float rib=1.-smoothstep(.009,.126+.56*fwidth(count),abs(fract(count+.5)-.5));
		float vein=1.-smoothstep(.014,.067+.72*fwidth(count),abs(fract(count*2.+.5)-.5));
		float side=(k==7 || k==8) ? 1. : .0;
		vec3 fin=mix(pigment*vec3(.42,.45,.427),vec3(.315,.249,.158),.38+.28*side);
		if(family==2 || family==7)fin=vec3(.569,.187,.048);
		if(family==4 || family==3)fin=vec3(.437,.171,.084);
		if(family==6 || family==5)fin=pigment*.49;
		c=mix(fin,ivory,.174*u+.059*vein*split);
		float mottled=cell(vec2(floor(count+.5),markings));
		c*=.89+.161*mottled+.062*sin(u*17.+UV.y*14.);
		c*=.67+.34*u+.117*sin(UV.y*15.+markings);
		c+=vec3(.125,.106,.092)*rib;
		c+=vec3(.009,.018,.022)*(1.-rib)*u;
		c*=1.-.256*smoothstep(.924,1.,u);
		if(family==8)c*=1.-.68*smoothstep(1.,1.61,sin(UV.y*33.)+cos(u*25.));
		BACKLIGHT=c*(.056+.213*u)*(1.-rib);
		gloss=.355-.122*rib;
		metal=.032;
		coat=.116;
	}
	float fresnel=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
	ALBEDO=clamp(c,.001,1.);
	EMISSION=shine+vec3(.029,.047,.051)*fresnel;
	ROUGHNESS=clamp(gloss,.102,.75);
	METALLIC=metal;
	SPECULAR=.518;
	CLEARCOAT=coat;
	CLEARCOAT_ROUGHNESS=.239;
}
