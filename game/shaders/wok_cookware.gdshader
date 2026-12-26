shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform int finish=0;
uniform float heat=0.;
uniform float fry=0.;
uniform vec3 pigment : source_color=vec3(.19,.19,.18);
varying vec3 p;
varying vec3 face;

float hash(vec2 q){
	vec3 v=fract(vec3(q.xyx)*vec3(.10311,.11369,.13787));
	v+=dot(v,v.yzx+19.19);
	return fract((v.x+v.y)*v.z);
}
float noise(vec2 p0){
	vec2 i=floor(p0),f=fract(p0);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
void vertex(){
	p=VERTEX;
	face=NORMAL;
}

void fragment(){
	vec3 a=abs(face);
	vec2 q=a.y>.635?p.xz:vec2((a.x>a.z?p.z:p.x),p.y);
	float wide=noise(q*8.719);
	float patina=noise(q*58.18);
	float grit=noise(q*415.31);
	float pores=noise(q*1132.77);
	float falloff=1.-smoothstep(.00064,.012,max(length(dFdx(q)),length(dFdy(q))));
	float freckles=(.59*grit+.41*pores-.5)*falloff;
	vec3 col=pigment;
	float rough=.395;
	float metal=0.;
	float bump=freckles*.103;
	float gloss=.437;
	vec3 lighting=vec3(.0);
	if(finish==0){
		// Hand hammered, seasoned metal, old oil flecks, circumferential scratches.
		float brushed=noise(q*vec2(38.,952.))-.5;
		float scrape=smoothstep(.721,.944,noise(q*vec2(23.,687.)));
		col*=.55+.446*wide+.411*patina+.84*freckles+.364*brushed*falloff;
		col+=vec3(.1,.071,.05)*scrape*falloff;
		rough=.482-.093*wide+.172*freckles;
		metal=.736;
		bump+=.052*(patina-.5)+brushed*.039*falloff;
	}else if(finish==1){
		vec2 v=(p.xz-vec2(.0,-1.907));
		float radius=length(v);
		float scratch=.5+.5*sin(radius*1184.+noise(v*32.)*4.);
		float charred=smoothstep(.197,.241,radius)*(1.-smoothstep(.236,.27,radius));
		float coat=1.-smoothstep(.183,.245,radius+.018*(wide+patina-1.));
		float shine=clamp(coat*(.39+.57*heat),.0,1.);
		col*=.52+.67*wide+.611*patina+.784*freckles+.31*scratch*falloff;
		col=mix(col,vec3(.062,.031,.013),charred*.392*(patina+.3));
		col=mix(col,col*vec3(.69,.552,.379),shine);
		rough=mix(.454,.145,shine)+.13*freckles;
		gloss=.72;
		metal=.593-.142*shine;
		// Small bubbles rise and burst in an irregular ring around the bread.
		float seconds=TIME*1.211;
		float ripple=noise(36.*v+vec2(.244,.519)*seconds);
		vec2 uv=v*128.+.071*vec2(sin(seconds*2.),cos(seconds*2.));
		vec2 i=floor(uv),d=fract(uv)-.5;
		float n=hash(i);
		d+=.16*vec2(hash(i+2.6)-.5,hash(i+6.3)-.5);
		float age=fract(seconds*(.45+n*.85)+25.*n);
		float dist=length(d);
		float bubble=1.-smoothstep(.032,.118,abs(dist-.225*sin(age*3.14159)));
		float ring=fry*step(.327,n)*smoothstep(.155,.175,radius)*(1.-smoothstep(.174,.202,radius+.013*(patina-.5)));
		float froth=bubble*ring*smoothstep(.0,.244,age)*(1.-smoothstep(.81,.999,age));
		col+=vec3(.284,.192,.086)*froth;
		bump+=.051*scratch*falloff+.089*froth+shine*(ripple-.5)*.082;
		lighting=vec3(.142,.079,.019)*froth;
	}else if(finish==2){
		// Hand-dipped porcelain. Faint pin holes, iron spotting, edge glaze.
		float dots=smoothstep(.836,.954,grit)*falloff;
		col*=.831+.104*wide+.113*patina+.156*freckles;
		col=mix(col,col*vec3(.493,.341,.229),dots*.78);
		rough=.202+.11*patina+.068*freckles;
		gloss=.311;
		bump*=.21;
	}else if(finish==3){
		// Kiln variation on the food jars, horizontal throwing marks.
		float ridges=sin(652.*p.y+wide*4.);
		float glaze=smoothstep(.14,.91,wide*.41+patina*.45+grit*.14);
		col*=.517+.834*glaze+.248*freckles+(.079+.061*patina)*ridges*falloff;
		rough=.24+.21*glaze+.078*freckles;
		gloss=.471;
		bump+=.032*ridges*falloff;
	}else if(finish==5){
		// A film of toasted sesame oil breaks into tiny amber lenses on
		// the soy dressing. The centre lies in the shadow of the greens.
		float radial=length(p.xz);
		vec2 cell=p.xz*95.+vec2(.171,-.118);
		vec2 pos=floor(cell);
		vec2 axis=fract(cell)-.5+.17*vec2(hash(pos)-.5,hash(pos+1.66)-.5);
		float width=.051+.171*hash(pos*1.493);
		float dist=length(axis*vec2(1.,.85));
		float spot=(1.-smoothstep(width-.013,width+.041,dist))*step(.51,hash(pos+.452));
		float rim=(1.-smoothstep(.009,.045,abs(dist-width)))*spot;
		float pools=.57*wide+.43*patina;
		float oil=smoothstep(.427,.659,pools);
		float occlusion=.546+.454*smoothstep(.062,.11,radial);
		if(p.y>.0)occlusion=.86;
		col*=.614+oil*.83+.336*patina;
		col+=vec3(.169,.070,.011)*spot+vec3(.233,.137,.051)*rim;
		col*=occlusion;
		rough=.167-.063*oil+.024*grit;
		gloss=.613;
		bump=spot*.114+rim*.092+oil*.046;
	}else{
		// Grease and splash marks along the range.
		float lower=1.-smoothstep(.956,1.385,p.y+wide*.057);
		float fleck=smoothstep(.825,.941,grit)*falloff;
		col*=.865+.125*wide+.048*patina+.038*freckles;
		col=mix(col,col*vec3(.71,.582,.393),lower*(.268+.412*patina+fleck*.578));
		rough=.362+.083*patina+.075*freckles;
		bump*=.46;
	}
	vec3 s=normalize(dFdx(VERTEX)+vec3(.00000001,0.,0.));
	vec3 t=normalize(dFdy(VERTEX)+vec3(0.,.00000001,0.));
	NORMAL=normalize(NORMAL-dFdx(bump)*s-dFdy(bump)*t);
	ALBEDO=clamp(col,vec3(.003),vec3(1.));
	EMISSION=lighting;
	METALLIC=metal;
	ROUGHNESS=clamp(rough,.111,.921);
	SPECULAR=gloss;
}
