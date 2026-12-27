shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D firing: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grain: source_color,filter_linear_mipmap,repeat_enable;
uniform bool solid_course=false;
uniform sampler2D grit:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D key_fret: filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 pos;
varying vec3 nrm;

void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	nrm=MODEL_NORMAL_MATRIX*NORMAL;
}
float rand_cell(vec2 c) {
	vec3 q=fract(c.xyx*vec3(.096,.107,.121));
	q+=dot(q,q.zyx+15.322);
	return fract(q.x*(q.y+q.z));
}
void fragment(){
	vec3 n=normalize(nrm);
	bool top=abs(n.y)>.74;
	bool face=abs(n.z)>abs(n.x);
	vec2 coord=face?pos.xy:pos.zy;
	vec3 dir=face?vec3(1.,0.,0.):vec3(0.,0.,1.);
	if(top){coord=pos.xz;dir=vec3(1.,0.,0.);}
	float h=pos.y;
	vec2 pitch=vec2(.55,.275);
	if(top) pitch=vec2(.55);
	vec2 line=(coord-(top?vec2(.0):vec2(.0,.218)))/pitch;
	vec2 cell=floor(line);
	vec2 loc=fract(line);
	vec2 edge=min(loc,1.-loc)*pitch;
	float seam=min(edge.x,edge.y);
	float fade=clamp(max(length(dFdx(coord)),length(dFdy(coord))),.001,.079);
	float micro=texture(grain,coord*1.91).r;
	float chip=texture(firing,coord*vec2(.828,.741)+.065).g;
	float clay=texture(grain,coord*vec2(.341,.274)).g;
	vec2 dents=texture(grit,coord*1.843).xy*2.-1.;
	float pores=min(.73,length(dents));
	float cloud=texture(firing,coord*vec2(.273,.294)+vec2(.323,.76)).r;
	float wet=(1.-smoothstep(.06,.44,h-.153*clay))*(.44+clay);
	float mineral=.77+.302*rand_cell(cell)+.137*rand_cell(cell.yx*1.733);
	vec3 ash=mix(vec3(.091,.105,.111),vec3(.217,.182,.143),smoothstep(.112,.533,clay+.312*cloud+.168*chip));
	vec3 pigment=ash*mineral*(.517+.666*chip+.591*micro+.378*clay+.289*cloud-.293*pores);
	float cut=seam+.016*(micro-.273)+.005*(chip-.29);
	float join=1.-smoothstep(.002-fade*.32,.008+fade*.63,cut);
	float rim=1.-smoothstep(.006,.016+fade,cut);
	float carving=step(.21,h)*(1.-step(1.052,h))*((top||solid_course)?.0:1.);
	vec2 uv=(coord-vec2(.0,.218))/.55;
	vec2 shift=vec2(.008,0.);
	float brake=1.-smoothstep(.029,.099,fade);
	float relief=texture(key_fret,uv).r;
	float side=texture(key_fret,uv+shift).r-texture(key_fret,uv-shift).r;
	float crown=texture(key_fret,uv+shift.yx).r-texture(key_fret,uv-shift.yx).r;
	float worn=smoothstep(.044,.311,chip+micro*.36)*carving;
	float bright=relief*.62-.327+(.176*side-.191*crown)*brake;
	pigment*=1.+worn*bright;
	pigment*=.913+.16*step(1.11,h)+.037*micro;
	float lichen=smoothstep(.28,.679,clay+.28*micro+.214*wet+.126*cloud);
	pigment=mix(pigment,vec3(.046,.058,.025),min(.81,.383*wet+.343*lichen));
	pigment*=1.-rim*.187;
	if(solid_course)pigment*=vec3(.871,.846,.81);
	pigment*=1.-.217*smoothstep(.369,.686,pores);
	ALBEDO=mix(pigment,vec3(.048,.045,.039),join*.661);
	vec2 slopes=vec2(side,crown)*worn*brake*.929;
	vec2 axis=vec2(.5)-step(vec2(.5),loc);
	slopes+=axis*(1.-smoothstep(vec2(.003),vec2(.012+fade),edge))*.657*brake;
	slopes+=dents*(.202+.146*rim)*brake;
	vec3 vertical=top?vec3(.0,.0,1.):vec3(.0,1.,.0);
	vec3 swept=normalize(n-dir*slopes.x-vertical*slopes.y);
	NORMAL=normalize((VIEW_MATRIX*vec4(swept,.0)).xyz);
	ROUGHNESS=.824+.11*join+.048*wet;
	SPECULAR=.208;
}
