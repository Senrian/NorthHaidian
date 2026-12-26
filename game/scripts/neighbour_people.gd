extends Node3D
## Counter staff use the existing CC0 Mint scans. Their shared mesh coordinates
## are in metres, with a neutral crown height of 1.90 m and forward along +Z.
const MODELS:=["asian-woman","chinese-woman-in-casual-clothes","asian-man"]
const HEIGHT:=[1.647,1.691,1.748]
const NECK:=Vector3(0.,1.585,.012)
const PHASE:=[.3,2.4,4.18]
const CLOTH_SHADER:="""
shader_type spatial;
render_mode cull_back, diffuse_burley;
uniform sampler2D cloth : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : hint_normal, filter_linear_mipmap;
uniform mat3 neck_axes;
uniform vec3 hinge;
uniform vec3 rise;
uniform float blink;
uniform float attending;
uniform int role;
varying vec3 rest;
mat2 bend(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat2(vec2(c,s),vec2(-s,c));
}
void vertex(){
	vec3 p = VERTEX;
	rest = p;
	float neck = smoothstep(1.515,1.65,p.y);
	float chest = smoothstep(.95,1.5,p.y);
	// Fold Chen's arms slightly towards the counter. His jacket has
	// separate arm weights. Lin's clasped hands are left intact.
	float elbow = role == 2 ? smoothstep(.26,.80,COLOR.r)*(1.-smoothstep(1.14,1.257,p.y)) : 0.;
	float angle = -elbow * ((p.x < 0. ? .30 : .48) + attending*.055);
	vec2 anchor = vec2(1.19,-.026);
	p.yz = anchor + bend(angle)*(p.yz-anchor);
	p.x -= sign(p.x)*elbow*.046*(1.-smoothstep(.88,1.20,p.y));
	NORMAL.yz = bend(angle)*NORMAL.yz;
	TANGENT.yz = bend(angle)*TANGENT.yz;
	BINORMAL.yz = bend(angle)*BINORMAL.yz;
	p = mix(p, hinge+neck_axes*(p-hinge),neck);
	p += chest*rise;
	p.z += .59*rise.y*smoothstep(.96,1.29,p.y)*(1.-smoothstep(1.39,1.51,p.y))*smoothstep(-.01,.12,p.z);
	VERTEX = p;
	NORMAL = normalize(mix(NORMAL,neck_axes*NORMAL,neck));
	TANGENT = normalize(mix(TANGENT,neck_axes*TANGENT,neck));
	BINORMAL = normalize(mix(BINORMAL,neck_axes*BINORMAL,neck));
}
float thread(vec2 q){
	return fract(sin(dot(q,vec2(47.23,62.37)))*34616.32);
}
float edge(float d,float r){
	return 1.-smoothstep(r*.62,r,abs(d));
}
// The bib follows the sweater's existing folds. The same coordinates
// describe its two shoulder straps, stitched hem, pouch and brass eyelets.
vec3 workcloth(vec3 p,vec3 c,float luma,float grainy){
	float x = abs(p.x);
	float y = p.y;
	float front = mix(smoothstep(.022,.079,p.z),1.,smoothstep(1.425,1.505,y));
	float mask = front * smoothstep(.068,.178,luma);
	float width = .112 + .075*(1.-smoothstep(1.07,1.40,y));
	float strap = .083 + .019*smoothstep(1.427,1.566,y);
	float band = (1.-smoothstep(.016,.0195,abs(x-strap)))*smoothstep(1.376,1.402,y);
	float bib = smoothstep(.861,.873,y)*(1.-smoothstep(1.426,1.43,y))*(1.-smoothstep(width-.003,width,x));
	float hem = max(edge(x-width+.008,.0021),edge(y-1.418,.0021));
	vec2 pouch = vec2(p.x-.026,y-1.127);
	pouch.y += .009*cos(pouch.x*16.);
	float pocket = max(abs(pouch.x)-.102,abs(pouch.y)-.066);
	vec3 green = vec3(.061,.139,.092);
	green *= .69+.58*luma+.22*(grainy-.5);
	green *= 1.-.16*edge(pocket-.003,.006);
	green *= 1.+.16*(1.-smoothstep(-.002,.001,pocket));
	green *= 1.+.14*edge(y-1.437,.014);
	float seam = max(max(hem,edge(pocket+.005,.0018)),edge(abs(x-strap)-.0145,.0018)*band);
	green = mix(green,vec3(.34,.335,.19),.57*seam);
	float stud = length(vec2(x-.083,y-1.404));
	green = mix(green,vec3(.54,.32,.098),edge(stud-.004,.003));
	vec3 dye = c*vec3(1.,.952,.821);
	return mix(dye,green,mask*max(bib,band));
}
void fragment(){
	vec3 c = texture(cloth,UV).rgb;
	vec3 p = rest;
	float y = p.y;
	float x = abs(p.x);
	float luma = dot(c,vec3(.2126,.7152,.0722));
	float fleck = thread(floor((p.xy+p.z*vec2(.41,.17))*690.));
	float pale = 1.-smoothstep(.11,.265,(c.r-c.g)/max(.06,c.r));
	float wool = 0.;
	if(role==0){
		// Preserve the dark hair over the jacket, and the actual shirt opening.
		wool = pale*smoothstep(.16,.48,luma)*smoothstep(.946,1.03,y)*(1.-smoothstep(1.571,1.594,y));
		float opening = .036+.048*smoothstep(1.291,1.563,y)+.008*(1.-smoothstep(1.122,1.201,y));
		float hem = abs(x-opening-.007);
		float blouse = smoothstep(-.014,.053,p.z)*(1.-smoothstep(.173,.206,p.z));
		float crimson = mix(1.,smoothstep(opening-.002,opening+.002,x),blouse);
		vec3 cardigan = vec3(.237,.047,.043) * (.22 + 1.12*luma + (fleck-.5)*.104);
		cardigan *= 1.-.24*edge(hem,.004)*blouse;
		float weave = smoothstep(.956,.999,sin(p.y*177.)*cos(p.x*171.))*smoothstep(.02,.10,p.z);
		cardigan += vec3(.039,.024,.013)*weave;
		c = mix(c,mix(c*vec3(.99,.892,.68),cardigan,crimson),wool);
	}else if(role==1){
		wool = smoothstep(.348,.605,luma)*smoothstep(.834,.895,y)*(1.-smoothstep(1.548,1.596,y));
		if(y>.85 && y<1.625){
			float piece = smoothstep(.85,.875,y)*(1.-smoothstep(1.604,1.625,y))*pale;
			c = mix(c,workcloth(p,c,luma,fleck),piece);
		}
	}else{
		wool = pale * smoothstep(.89,.934,y)*(1.-smoothstep(1.566,1.593,y))*(1.-smoothstep(.033,.103,luma));
		vec3 jacket = vec3(.051,.080,.10)*(.097+55.*luma+(fleck-.5)*.071);
		float seam = edge(y-1.317,.004)*smoothstep(.061,.09,x)*(1.-smoothstep(.144,.159,x))*smoothstep(.063,.1,p.z);
		jacket *= 1.-.37*seam;
		c = mix(c,jacket,wool);
	}
	if(y>1.60){
		// Temple streaks, a faint beard shadow and the folds beneath the eyes
		// live in rest space so that they follow every glance and nod.
		float grey = 1.-smoothstep(.012,.045,luma);
		float strand = thread(floor(vec2(p.x*1042.+p.y*163.,p.z*561.)));
		float sides = smoothstep(.054,.1,x);
		float silver = grey*smoothstep(1.682,1.807,y)*(.24+.76*sides)*(.45+.55*strand);
		c += vec3(.107,.11,.11)*silver*(role==2 ? 1.1 : (role==0 ? .25 : 0.));
		float face = smoothstep(.062,.095,p.z)*smoothstep(.106,.236,luma);
		float eyeline = role==0 ? 1.763 : (role==1 ? 1.755 : 1.758);
		float center = role==2 ? .033 : .037;
		if(role!=1){
			float q = (x-center)/.022;
			float hollow = (y-eyeline+.015)-.005*q*q;
			float crease = edge(hollow,.0018)*edge(x-center,.024);
			float fold = edge(x-(.024+(1.705-y)*.374),.0036)*edge(y-1.687,.028);
			float age = role==0 ? .54 : 1.;
			c *= vec3(1.,.982,.951)*(1.+face*age*((fleck-.5)*.052-.135*crease-.124*fold));
			if(role==2){
				float jaw = 1.-smoothstep(1.649,1.735-.052*(1.-sides),y);
				c *= 1.-.235*jaw*face*(.42+.58*fleck);
				c *= 1.-.112*face*edge(y-1.797-.004*cos(63.*p.x),.0016);
			}
		}
		if(p.z>.067 && x<.07){
			float dx = x-center;
			float dy = y-eyeline-.023*dx;
			float lid = sqrt(dx*dx/.000485+dy*dy/.000093);
			float w = (1.-smoothstep(.79,1.15,lid))*smoothstep(.03,.51,blink);
			float roll = smoothstep(-.0018,.0018,dy+.0155*blink-.009);
			vec3 skin = (role==0 ? vec3(.60,.425,.347) : (role==1 ? vec3(.47,.267,.189) : vec3(.477,.263,.189)));
			skin *= .85 + .135*smoothstep(-.008,.007,dy) + .04*(fleck-.5);
			skin *= 1.-.55*edge(dy+.003-.003*dx*dx/.000485,.0017);
			c = mix(c,skin,w*roll);
			float light = length(vec2(dx+(p.x>0.?-.001:.001),dy-.001));
			c += vec3(.137,.124,.099)*edge(light,.0016)*(1.-blink);
		}
	}
	ALBEDO = c;
	NORMAL_MAP = texture(grain,UV).rgb;
	NORMAL_MAP_DEPTH = .57;
	ROUGHNESS = mix(.69,.87,wool);
	SPECULAR = .265;
}
"""
static var shared:Shader
var hub
var role:int
var mat:ShaderMaterial
var head:Node3D
var clock:=0.
var turn:=Vector3.ZERO
var look:=0.
var nod:=1.
var blink_at:=1.2
var close:=false
var random:=RandomNumberGenerator.new()
var interval:=0.

static func build(h,parent:Node3D,kind:int)->void:
	if kind<0 or kind>=MODELS.size():return
	var actor:=new()
	actor.name=["Lin","Zhou","Chen"][kind]
	actor.hub=h
	actor.role=kind
	parent.add_child(actor)
	actor._dress()
	if kind==0:preload("res://scripts/pedestrians.gd").street_life(h.world)

func _dress()->void:
	var packed:=load("res://assets/people/%s.glb"%MODELS[role]) as PackedScene
	var prefab:=packed.instantiate()
	var scan:=prefab.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var skin:=scan.mesh.surface_get_material(0) as StandardMaterial3D
	var body:=MeshInstance3D.new()
	body.name="Shopkeeper"
	body.mesh=scan.mesh
	body.visibility_range_end=64.
	body.extra_cull_margin=.26
	body.lod_bias=2.
	if not shared:
		shared=Shader.new()
		shared.code=CLOTH_SHADER
	mat=ShaderMaterial.new()
	mat.shader=shared
	mat.set_shader_parameter("cloth",skin.albedo_texture)
	mat.set_shader_parameter("grain",skin.normal_texture)
	mat.set_shader_parameter("role",role)
	mat.set_shader_parameter("hinge",NECK)
	mat.set_shader_parameter("neck_axes",Basis.IDENTITY)
	body.material_override=mat
	add_child(body)
	prefab.free()
	var size:float=HEIGHT[role]/body.mesh.get_aabb().size.y
	scale=Vector3(size*(1.047 if role==2 else 1.),size,size)
	head=Node3D.new()
	head.name="Headwear"
	add_child(head)
	if role==1:_weave_hat()
	else:_glasses()
	random.seed=77142+role*172
	clock=PHASE[role]
	blink_at=clock+random.randf_range(1.4,3.3)

func _process(dt:float)->void:
	interval+=dt
	if interval<.025 or not is_instance_valid(head):return
	var p:Vector3=to_local(hub.player.camera.global_position)
	var d:=p.length_squared()
	if d>256. and interval<.35:return
	var step:=minf(interval,.115)
	interval=0.
	if d>1089.:return
	clock+=step
	var near:=p.z>.50 and d<21. and absf(p.x)<p.z*1.06 and p.y<3.42
	if near and not close:
		nod=0.
		close=true
	elif close and (p.z<.21 or d>30. or absf(p.x)>p.z*1.45):
		close=false
	look=lerpf(look,1. if near else 0.,1.-exp(-step*4.8))
	nod=minf(nod+step,1.)
	if clock>blink_at+.186:blink_at=clock+random.randf_range(2.23,5.172)
	var age:=clock-blink_at
	var blink:=smoothstep(-.012,.046,age)*(1.-smoothstep(.072,.177,age))
	var nod_curve:=smoothstep(.105,.327,nod)*(1.-smoothstep(.354,.704,nod))
	var relax:=sin(clock*.67+1.1)*.115+cos(clock*.309)*.085
	var focus:=clampf(atan2(p.x,maxf(p.z,.42)),-.407,.407)
	var pitch:=clampf(atan2(1.76-p.y,maxf(.81,p.z)),-.149,.165)
	var yaw:=lerpf(relax,focus,look)
	pitch=lerpf(.096+.065*cos(clock*.928),pitch,look)+nod_curve*(.164 if role!=2 else .12)
	var target:=Vector3(pitch+.007*sin(clock*1.68),yaw+.009*sin(clock*1.079),.018*sin(clock*.69))
	turn=turn.lerp(target,1.-exp(-step*10.4))
	var axes:=Basis.from_euler(turn)
	var breath:=sin(clock*(1.58+role*.081))+.16*sin(clock*3.03)
	var lift:=Vector3(.005*sin(clock*.912),.004*breath,.003*breath+.012*look+.009*nod_curve)
	head.transform=Transform3D(axes,NECK+lift-axes*NECK)
	mat.set_shader_parameter("neck_axes",axes)
	mat.set_shader_parameter("rise",lift)
	mat.set_shader_parameter("blink",blink)
	mat.set_shader_parameter("attending",look)

# Each accessory is a single mesh. The hinge is shared with the scan, keeping
# the glasses behind the brow and the hat square to the head as it turns.
func _finish(st:SurfaceTool,material_name:String,metal:float)->void:
	st.index()
	var mi:=MeshInstance3D.new()
	mi.name=material_name
	mi.mesh=st.commit()
	var paint:=StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo=true
	paint.vertex_color_is_srgb=true
	paint.cull_mode=BaseMaterial3D.CULL_DISABLED
	paint.metallic=metal
	paint.roughness=.36 if metal>.0 else .89
	mi.material_override=paint
	mi.visibility_range_end=24. if metal>.0 else 51.
	if metal>.0:mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	head.add_child(mi)

func _join(st:SurfaceTool,a:Array,b:Array)->void:
	for i in a.size():
		var j:=(i+1)%a.size()
		for item in [a[i],b[i],b[j],a[i],b[j],a[j]]:
			st.set_normal(item[1])
			st.set_color(item[2])
			st.add_vertex(item[0])

func _wire(st:SurfaceTool,points:Array,radius:float,color:Color,loop:=false)->void:
	var last:=[]
	var ref:=Vector3.BACK
	for k in points.size()+int(loop):
		var i:=k%points.size()
		var before:Vector3=points[posmod(i-1,points.size()) if loop else maxi(0,i-1)]
		var after:Vector3=points[(i+1)%points.size() if loop else mini(i+1,points.size()-1)]
		var direction:=(after-before).normalized()
		if absf(ref.dot(direction))>.92:ref=Vector3.UP
		var right:=direction.cross(ref).normalized()
		ref=right.cross(direction).normalized()
		var ring:=[]
		for n in 7:
			var axis:=ref*cos(n*TAU/7.)+right*sin(n*TAU/7.)
			ring.append([points[i]+radius*axis,axis,color])
		if not last.is_empty():_join(st,last,ring)
		last=ring

func _glasses()->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lin:=role==0
	var color:=Color("94603c") if lin else Color("312c28")
	var gold:=Color("c19059")
	var center:=1.763 if lin else 1.758
	var front:=.116 if lin else .135
	for side:float in [-1.,1.]:
		var rim:=[]
		for k in 40:
			var angle:=TAU*k/40.
			var u:=cos(angle)
			var v:=sin(angle)
			var shape:=.92 if lin else .68
			var dx:=signf(u)*pow(absf(u),shape)
			var dy:=signf(v)*pow(absf(v),shape)
			var x:=.039+dx*.0305
			var y:=center+dy*(.024 if lin else .021)+.0016*dx
			rim.append(Vector3(side*x,y,front-.011*dx-.002*dy*dy))
		_wire(st,rim,.00155 if lin else .00253,color,true)
		_wire(st,[Vector3(side*.069,center+.008,front-.012),Vector3(side*.081,center+.008,front-.017),Vector3(side*.084,center+.008,.048),Vector3(side*.086,center+.001,.006),Vector3(side*.085,center-.019,-.013)],.00236 if lin else .00314,color)
		_wire(st,[Vector3(side*.075,center+.009,front-.013),Vector3(side*.08,center+.009,front-.017)],.00334,gold)
		_wire(st,[Vector3(side*.013,center-.01,front+.008),Vector3(side*.013,center-.012,front-.003)],.0022,gold)
	_wire(st,[Vector3(-.009,center+.004,front+.01),Vector3(-.005,center+.008,front+.012),Vector3(.005,center+.008,front+.012),Vector3(.009,center+.004,front+.01)],.00196 if lin else .00274,color)
	_finish(st,"ReadingGlasses",.57 if lin else .29)

func _weave_hat()->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Radius and height along the hollow crown, binding ribbon and rolled edge.
	var profile:=[Vector2(.001,1.935),Vector2(.034,1.941),Vector2(.058,1.947),Vector2(.085,1.942),
		Vector2(.095,1.932),Vector2(.103,1.909),Vector2(.108,1.879),Vector2(.112,1.867),
		Vector2(.114,1.863),Vector2(.116,1.844),Vector2(.117,1.841),Vector2(.12,1.839),
		Vector2(.136,1.836),Vector2(.148,1.834),Vector2(.167,1.831),Vector2(.179,1.827),
		Vector2(.192,1.822),Vector2(.202,1.816),Vector2(.206,1.815),Vector2(.207,1.811),
		Vector2(.204,1.809),Vector2(.199,1.812)]
	var last:=[]
	for i in profile.size():
		var r:Vector2=profile[i]
		var slope:Vector2=profile[mini(profile.size()-1,i+1)]-profile[maxi(0,i-1)]
		var ring:=[]
		var flax:=Color("dbb67b") if i%2==0 else Color("cba260")
		if i in [7,8,9,10]:flax=Color("536042") if i==8 else Color("404833")
		if i>=18:flax=Color("93683b")
		for k in 96:
			var a:=TAU*k/96.
			var edge_w:=smoothstep(.115,.208,r.x)
			var y:=r.y+edge_w*(.009*cos(a*2.+1.75)+.003*cos(a*5.)+.004*cos(a))
			var radius:=r.x+.0007*sin(31.*a+i*1.1)
			var pos:=Vector3(-radius*sin(a),y,radius*1.107*cos(a)+.005)
			var normal:=Vector3(slope.y*sin(a),slope.x,-slope.y*cos(a)).normalized()
			var value:=.945+.04*sin(37.*a)+.049*sin(i*2.36+k*.87)
			ring.append([pos,normal,Color(flax.r*value,flax.g*value,flax.b*value)])
		if not last.is_empty():_join(st,last,ring)
		last=ring
	_finish(st,"GardenSunhat",0.)
