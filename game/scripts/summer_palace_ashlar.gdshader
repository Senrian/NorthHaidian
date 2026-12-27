shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Facade, weathered coping, pale baluster, carved slab. Localised to
// Longevity Hill so the brick pitch does not change elsewhere in the city.
uniform int finish=0;
uniform sampler2D calcite:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D pores:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D grit:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D design:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
varying vec3 site;
varying vec3 direction;
varying vec2 bud;

void vertex(){
	site=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz+vec3(792.,.0,.0);
	direction=MODEL_NORMAL_MATRIX*NORMAL;
	bud=VERTEX.xz;
}

float speck(vec2 p){
	vec3 v=fract(p.xyx*vec3(.169,.189,.133));
	v+=dot(v,v.yzx+31.17);
	return fract((v.x+v.z)*v.y);
}

// Paired scalloped outlines and a short centre vein, cut into the bud.
// Distance is measured from a petal's rolled lip in local coordinates.
vec3 petal(float angle,float y){
	float side=abs(fract(angle+.5)*2.-1.);
	float rim=.887-.837*pow(side,1.619);
	float edge=y-rim;
	float intensity=smoothstep(-.14,.207,y)*(1.-smoothstep(.842,.97,y));
	float groove=1.-smoothstep(.013,.065,abs(edge));
	float fold=1.-smoothstep(.009,.077,abs(edge+.104));
	float line=(1.-smoothstep(.016,.067,side))*(1.-smoothstep(.419,.708,y));
	return vec3(groove,fold,line)*intensity;
}

void fragment(){
	vec3 n=normalize(direction);
	if(!FRONT_FACING)n=-n;
	float h=site.y;
	bool face=abs(n.z)>abs(n.x);
	bool cap=abs(n.y)>.682;
	vec2 at=face?site.xy:site.zy;
	vec3 tangent=face?vec3(1.,0.,0.):vec3(0.,0.,1.);
	vec3 axis=vec3(0.,1.,0.);
	if(cap){
		at=site.xz;
		tangent=vec3(1.,0.,0.);
		axis=vec3(0.,0.,1.);
	}
	float pixel=clamp(max(length(dFdx(at)),length(dFdy(at))),.0003,.22);
	float sharp=1.-smoothstep(.017,.096,pixel);
	vec2 skew=mat2(vec2(.937,.348),vec2(-.348,.937))*at;
	float sand=texture(calcite,skew*vec2(.471,.513)).r;
	float grey=texture(pores,at*vec2(.331,.258)+vec2(.287,.442)).g;
	float stain=texture(pores,at*vec2(.104,.046)+vec2(.081,.176)).r;
	float fine=texture(pores,skew*vec2(1.713,1.852)).r;
	float water=texture(pores,vec2(at.x*.837+.021*grey,(cap?at.y:h)*.119)).g;
	vec2 pebbles=texture(grit,skew*1.441).rg*2.-1.;
	float pits=clamp(length(pebbles),.0,.79);
	float heel=1.-smoothstep(.06,1.23,h-.747*grey);
	float seep=smoothstep(.517,.928,water+.229*grey+.173*stain);
	float bloom=smoothstep(.615,.983,grey+.416*stain+.24*fine);
	vec3 color;
	float rough=.768;
	vec2 slope=pebbles*.139*sharp;
	float carving=.0;
	if(finish==0){
		// Staggered slabs with a small change in lift, stagger and depth per
		// course. Taper mortar contrast as it falls below a pixel.
		float level=h/.354+.037*sin(h*4.231)+.089*sin(h*.986);
		if(cap)level=at.y/.372;
		float row=floor(level);
		float span=.843+.519*speck(vec2(row,6.671));
		float u=at.x/span+mod(row,2.)*.5+.22*speck(vec2(38.,row));
		vec2 grid=vec2(u,level);
		vec2 block=floor(grid);
		vec2 f=fract(grid);
		vec2 edge=min(f,1.-f)*vec2(span,.354);
		float chips=.012*(fine-.249)+.011*(grey-.184)-.008*pits;
		float cut=min(edge.x,edge.y)+chips;
		float seam=(1.-smoothstep(.002-.23*pixel,.008+.47*pixel,cut))*(1.-.77*smoothstep(.019,.127,pixel));
		float worn=1.-smoothstep(.009,.029+.39*pixel,cut);
		float a=speck(block);
		float b=speck(block.yx*1.813+vec2(.13,.77));
		float c=speck(vec2(8.1,row));
		vec3 slab=mix(vec3(.162,.165,.158),vec3(.322,.277,.212),clamp(.479*b+.677*stain+.16*grey,.0,1.));
		float repair=smoothstep(.61,.936,a)*smoothstep(.372,.714,c+.18*b);
		slab=mix(slab,vec3(.199,.201,.193),repair*.838);
		color=slab*(.53+.531*a+.182*b+.125*c);
		color*=.453+.412*sand+.694*grey+.438*fine+.537*stain-.297*pits;
		color*=1.-.136*worn*(.627+step(.5,f.y));
		color=mix(color,vec3(.107,.095,.081)*(.632+.572*grey+.361*fine),seam*.853);
		// Water follows the short vertical joints and collects under drip courses.
		float depth=max(.0,25.614-h);
		float trickle=1.-smoothstep(.012,.121,edge.x+.068*grey);
		float darken=(.069+.344*seep+.066*trickle)*(1.-smoothstep(.0,19.,depth));
		float foot=heel;
		if(abs(site.x)>14.54 && site.z<13.33){
			vec2 hill=vec2(site.x/92.,(site.z+14.)/30.);
			float ground=24.*sqrt(max(.0,1.-dot(hill,hill)));
			foot=max(foot,1.-smoothstep(-.5,3.87,h-ground-2.644*grey));
		}
		color*=1.-darken-.147*seep;
		color=mix(color,vec3(.052,.066,.031)*(.739+grey),clamp(.182*bloom+.339*foot+.454*seep*bloom,.0,.699));
		color+=vec3(.052,.051,.046)*smoothstep(.503,.851,water+.164*stain)*(.324+seam);
		slope+=(vec2(.5)-step(vec2(.5),f))*(1.-smoothstep(vec2(.003),vec2(.019+pixel),edge))*.714*sharp;
		rough=.803+.089*seam+.082*pits;
	}else{
		float leaf=abs(sin(at.x*2.149+at.y*4.142+grey*4.293+fine*.326));
		float vein=(1.-smoothstep(.017,.171,leaf))*(.131+.431*stain);
		vec3 tint=finish==1?vec3(.368,.337,.278):vec3(.512,.477,.405);
		color=tint*(.652+.241*sand+.294*grey+.303*fine+.296*stain-.253*pits-.251*vein);
		color*=1.-.167*heel-.124*seep;
		color=mix(color,vec3(.093,.097,.051),bloom*(.071+.143*heel+.139*seep));
		rough=.679+.128*pits;
		slope*=.82;
		if(finish==4){
			float angle=atan(bud.x+.000001,bud.y+.000002)*1.27323954;
			float y=UV.y;
			vec3 cut=petal(angle,(y-1.105)/.173)+petal(angle+.5,(y-1.188)/.187);
			float flute=sin(3.14159265*angle);
			float layer=smoothstep(1.07,1.178,y)*(1.-smoothstep(1.307,1.358,y));
			carving=(.01*flute*flute*layer+dot(cut,vec3(-.0048,.0029,-.0026)))*sharp;
			color*=1.-dot(cut,vec3(.282,-.141,.163))*sharp-.116*flute*flute*layer;
		}
		if(finish==3){
			// A panel's brightness is a depth field, not pigment. Reconstruct a
			// shallow relief in view space on both flat and sloping stair cheeks.
			vec3 mark=texture(design,UV).rgb;
			float q=dot(mark,vec3(.471,.476,.053));
			float centre=UV.y>.742?.349:.177;
			float relief=clamp(q-centre,-.221,.462);
			carving=relief*(UV.y>.742?.022:.04)*sharp;
			color*=.877+.392*relief-.221*smoothstep(.069,.192,-relief);
		}
	}
	vec3 bumped=normalize(n-tangent*slope.x-axis*slope.y);
	vec3 view=normalize(mat3(VIEW_MATRIX)*bumped);
	NORMAL=view;
	if(finish>=3){
		vec3 dx=dFdx(VERTEX);
		vec3 dy=dFdy(VERTEX);
		vec3 ax=cross(dy,view);
		vec3 ay=cross(view,dx);
		float denom=dot(ax,dx);
		vec3 grad=ax*dFdx(carving)+ay*dFdy(carving);
		vec3 engrave=sign(denom)*grad/max(abs(denom),.0000001);
		NORMAL=normalize(view-engrave/max(1.,length(engrave)*1.418));
	}
	ALBEDO=clamp(color,vec3(.017),vec3(.792));
	ROUGHNESS=rough;
	SPECULAR=.226;
}
