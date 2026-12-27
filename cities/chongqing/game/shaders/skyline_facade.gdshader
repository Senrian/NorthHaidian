shader_type spatial;
render_mode cull_back;
uniform float dark = 0.;
varying vec3 v_position;
varying vec3 v_normal;
varying flat vec2 elevation;

void vertex() {
	elevation=UV2;
	v_position=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	v_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

float salt(vec2 q) {
	vec3 p=fract(q.xyx*vec3(.1031,.1193,.11369));
	p+=dot(p,p.yzx+31.32);
	return fract((p.x+p.y)*p.z);
}

float line(float d,float half_width,float aa) {
	return (1.-smoothstep(max(half_width-aa,0.),half_width+aa,abs(d)))*min(1.,1.55*half_width/aa);
}

float join(float metre,float spacing) {
	return abs(fract(metre/spacing+.5)-.5)*spacing;
}

// Small local reflections supplement the sky probe. A shallow reflected ray
// crosses dark, irregular rooflines, and high rays see open sky instead.
vec3 skyline(vec3 reflected,vec3 p,float lit) {
	float run=reflected.x*.73+reflected.z*.88+p.x*.0006+p.z*.0009;
	float x=run*22.;
	float y=reflected.y*15.+p.y*.029;
	float roof=floor(x);
	float h=salt(vec2(roof,11.)) * 5.7 + 1.3;
	float line_of_flats=1.-smoothstep(h-.09,h+.11,y);
	float lit_room=salt(vec2(floor(x*4.8),floor(y*4.2)));
	float night=step(.68,lit_room)*step(.05,y)*line_of_flats;
	vec3 sky=mix(vec3(.32,.44,.54),vec3(.035,.112,.246),smoothstep(.03,.72,reflected.y));
	sky=mix(sky,vec3(.051,.077,.094),line_of_flats);
	return mix(sky,vec3(.025,.059,.108)+vec3(.74,.48,.22)*night*.48,lit);
}

void fragment() {
	int style=int(floor(COLOR.a*255.+.5));
	float seed=elevation.x;
	float pitch=max(elevation.y,.7);
	vec3 base=pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
	vec3 eye=normalize(CAMERA_POSITION_WORLD-v_position);
	vec3 n=normalize(v_normal);
	vec3 tangent=normalize(vec3(n.z+.00001,0.,-n.x));
	vec3 vertical=cross(n,tangent);
	float incidence=max(.033,dot(eye,n));
	vec2 ray=-vec2(dot(eye,tangent),dot(eye,vertical))/incidence;
	vec2 aa=max(fwidth(UV)*.58,vec2(.002));
	float footprint=max(aa.x,aa.y);
	float details=1.-smoothstep(.12,.62,footprint);
	float far_fade=smoothstep(.72,2.2,footprint);
	float variant=salt(vec2(seed,.963));
	float section=style==2 || style==8 || style==9 ? 2.08 : (style==4 ? 2.36 : mix(1.38,1.91,variant));
	float x=UV.x;
	float y=UV.y;
	vec2 cell=vec2(section,pitch);
	vec2 local=fract(UV/cell)*cell;
	vec2 grid=floor(UV/cell);
	float row=salt(vec2(seed*.531,grid.y));
	float pane=salt(grid+seed*1.44);
	float suite=salt(vec2(floor((grid.x+row)*.333),grid.y)+seed);
	float dx=min(local.x,section-local.x);
	float dy=min(local.y,pitch-local.y);
	float mill=style==9 ? .24 : (style==2 ? .115 : .037);
	float jamb=line(dx,mill,aa.x);
	float rail=line(dy,.072,aa.y);
	float lintel=line(local.y-pitch*.782,.032,aa.y);
	float frames=max(jamb,max(rail,lintel*.92));
	float fenestration=smoothstep(.0,.15+aa.y,dy)*smoothstep(.0,.07+aa.x,dx);
	float banding=style==2 || style==9 || style==8 ? .25 : (style==4 ? .063 : .13);
	float fascia=1.-smoothstep(pitch*banding-aa.y,pitch*banding+.11+aa.y,local.y);
	float side_wall=style==2 || style==9 ? line(dx,section*.126,aa.x) : .0;
	fascia=max(side_wall,fascia);
	// Vary the normal per pane, with the slight bow visible on long elevations.
	vec2 tilt=((local/cell-.5)*.015+vec2(pane-.5,row-.5)*.012)*details;
	vec3 bent=normalize(n+tangent*tilt.x+vertical*tilt.y);
	vec3 refl=reflect(-eye,bent);
	float fresnel=pow(1.-min(incidence,1.),3.);
	vec3 reflection=skyline(refl,v_position,dark);
	vec3 color=base*(.43+.32*row+.11*pane);
	vec3 emission=vec3(.0);
	float metal=.32;
	float rough=.136;
	if (style==5 || style==6) {
		// Ventilated cast glass on the opera house, folded shell on the
		// sky conservatory. Both use the same laminated-panel joints.
		float strip=style==5 ? 2.62 : 2.05;
		float rib=max(line(join(x,strip),.041,aa.x),line(join(y,1.26),.029,aa.y));
		float mullion=max(line(join(x,strip*3.),.096,aa.x),line(join(y,6.3),.077,aa.y));
		float warm=sin(v_position.x*.056+v_position.y*.136+TIME*.225)*.5+.5;
		float stories=salt(floor(UV/vec2(strip,1.26))+seed);
		vec3 surface=base*(.72+.18*stories+.11*abs(n.x));
		color=mix(surface,vec3(.11,.16,.17),rib*.67);
		color=mix(color,vec3(.43,.47,.46),mullion*.66);
		if(style==5) {
			float pos=v_position.y-23.;
			float light=.45+.34*abs(n.z)+.14*abs(n.y);
			float wave=sin(v_position.x*.11+v_position.z*.053+TIME*.32)*.56+.6;
			vec3 tint=mix(vec3(.045,.71,.91),vec3(.13,.31,.97),warm);
			float red=smoothstep(-.25,.55,sin(TIME*.178+.6+pos*.056));
			tint=mix(tint,mix(vec3(.96,.047,.039),vec3(1.,.47,.151),warm),red);
			float silk=.35*exp(-abs(pos-13.-wave*12.)*.35);
			emission=tint*(.63+silk)*light*dark*(.83+.17*stories)*(1.-.5*rib-.24*mullion);
			rough=.31;
		} else {
			vec3 tint=mix(vec3(1.,.51,.19),vec3(1.,.87,.59),warm);
			emission=tint*dark*(.52+.32*stories)*(1.-.46*rib+.68*mullion);
		}
		fascia=0.;
		frames=mullion;
	} else {
		// Intersect the ray first with the nearer of floor/ceiling, room
		// partition and rear wall. This also works on rotated, curved towers.
		float span=section*3.;
		float room_x=mod(x,span);
		float room_y=clamp(local.y,.018,pitch-.018);
		float hit_wall=(ray.x>0. ? span-room_x : room_x)/max(abs(ray.x),.008);
		float hit_floor=(ray.y>0. ? pitch-room_y : room_y)/max(abs(ray.y),.008);
		float depth=min(5.8,min(hit_wall,hit_floor));
		float floor_hit=step(hit_floor,depth+.002);
		float soffit=floor_hit*step(.0,ray.y);
		vec2 screen=vec2(room_x,room_y)+depth*ray;
		vec2 ceiling=vec2(screen.x,depth);
		float tiles=max(line(join(ceiling.x,.72),.012,aa.x),line(join(depth,.72),.012,aa.y));
		vec2 light_cell=abs(fract(ceiling/vec2(2.68,1.98))-.5)*vec2(2.68,1.98);
		float fluorescent=line(light_cell.x,.65,aa.x)*line(light_cell.y,.116,aa.y)*soffit*details;
		float partitions=step(hit_wall,depth+.002);
		float walls=.66+.23*partitions+.12*soffit-.28*floor_hit*(1.-soffit)-.11*tiles*details;
		float board=step(.002,depth-2.21);
		vec2 distance_at_desk=vec2(room_x,room_y)+ray*2.21;
		float desk=1.-smoothstep(.70,.90,distance_at_desk.y);
		float lcd=line(distance_at_desk.y-1.19,.225,aa.y)*line(join(distance_at_desk.x,1.54),.38,aa.x);
		float blocked=max(desk,lcd)*details*board;
		float drop=smoothstep(.43,.97,suite*.85+pane*.15);
		float hem=pitch-.15-drop*(pitch*.73);
		float blind=smoothstep(hem-aa.y,hem+.025+aa.y,local.y)*step(.08,drop);
		float slats=.91+.09*cos(y*125.)*(1.-smoothstep(.004,.024,aa.y));
		vec3 blind_tint=mix(vec3(.195,.20,.194),vec3(.39,.354,.28),row)*slats;
		vec3 tint=mix(vec3(1.,.52,.208),vec3(.64,.842,1.),row*.45+suite*.55);
		float code=salt(vec2(floor(grid.x*.33333),grid.y)+seed*.7528);
		float active=smoothstep(.51,.634,code)*smoothstep(.09,.16,row);
		if(style==2 || style==3 || style==8) {
			tint=mix(vec3(.99,.465,.19),vec3(.974,.846,.616),suite);
			active=smoothstep(.491,.624,pane*.56+code*.44);
		}
		if(style==4) {
			tint=mix(vec3(1.,.5,.175),vec3(.96,.892,.82),row);
			active=.79;
			blind*=.23;
		}
		float cavity=.72+.28*fenestration;
		vec3 reflected=reflection*(.24+.27*fresnel);
		color=(color*walls+.054*soffit+reflected)*cavity*(1.-blocked*.58);
		color=mix(color,blind_tint,.66*blind);
		float on=active*(.076+.181*row+.102*soffit+.063*suite);
		on=mix(on,.071,far_fade*.7);
		float coverage=cavity*(1.-.8*blocked)*(1.-blind*.72);
		emission=tint*coverage*(.017*active+dark*on+fluorescent*active*(.19+dark*1.04));
		vec3 slab=style==2 || style==9 ? base*1.68 : base*.51;
		color=mix(color,slab,fascia);
		emission*=1.-fascia*.95;
		vec3 batten=mix(vec3(.047,.063,.073),vec3(.241,.275,.283),variant);
		if(style==9 || style==2) batten=base*1.25;
		color=mix(color,batten,frames);
		emission*=1.-.93*frames;
		color*=1.-dark*.265;
		// Podium coves, warm sail edges, staggered office light strips.
		if(style==1 || style==7 || style==10) {
			float phase=v_position.x*.012+v_position.y*.019+TIME*.185;
			float streak=line(join(x,style==1 ? 5.82 : 4.53),style==1 ? .158 : .131,aa.x);
			float veil=smoothstep(.7,1.,sin(phase));
			vec3 led=mix(vec3(.035,.215,.681),vec3(.02,.79,1.),.48+.45*sin(phase));
			if(style==1) led=mix(vec3(1.,.35,.057),vec3(1.,.78,.43),.43+veil*.54);
			if(style==10) led=mix(vec3(.75,.097,.115),vec3(1.,.682,.238),.43+.39*sin(phase));
			emission+=led*dark*streak*(style==1 ? 1.24+1.13*veil : .53+1.21*veil);
			if(style==7 || style==10) {
				float river=sin(v_position.x*.014+TIME*.24)*29.+108.;
				float curl=exp(-.038*abs(v_position.y-river));
				emission+=led*dark*curl*(.19+.32*streak+.26*jamb);
			}
		}
		if(style==4 || style==8) {
			emission+=vec3(1.,.57,.26)*dark*line(local.y-pitch*.92,.076,aa.y)*.64;
		}
		rough+=.19*frames+.22*fascia+.058*far_fade;
		metal+=frames*.125;
	}
	NORMAL=normalize(mat3(VIEW_MATRIX)*mix(bent,n,max(frames,fascia)));
	ROUGHNESS=clamp(rough,.09,.85);
	METALLIC=metal;
	SPECULAR=.65;
	ALBEDO=color;
	EMISSION=max(emission,vec3(.0));
}
