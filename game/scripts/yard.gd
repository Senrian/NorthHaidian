extends Node3D
## All layout dimensions are in metres relative to the centre of the main hall.
const O:=Vector3(-935.,0.,-2148.)
const K:=Vector3(12.6,0.,.5)
const G:=.029
const END:=14.06
const W:=18.1
var h
var main_room
var kitchen
var editor
var mats:Dictionary={}
var rng:=RandomNumberGenerator.new()
var patio:ShaderMaterial
var warm:Array[OmniLight3D]=[]
var lamps:Array[StandardMaterial3D]=[]
var prev_weather:=-2
var lamp_level:=-1.
var catalog:Dictionary={}
var garden_on:=true
var gate_posts:Array[Node3D]=[]
var gate_open:=true
var gate_busy:=false
var door:StaticBody3D
var yards:Node3D
var plot:Node3D
var bench_lamp:OmniLight3D

static func install(hub):
	var site:=new()
	site.name="LakeOrchard"
	site.h=hub
	site.position=O
	hub.add_child(site)
	site._make()
	return site

func _make()->void:
	rng.seed=214585
	_materials()
	_planting()
	_ground()
	_fence()
	_gate()
	_landscape()
	_worktable()
	kitchen=preload("res://scripts/country_kitchen.gd").install(h,O+K)
	main_room=preload("res://scripts/farmhouse.gd").install(h,O)
	h.add_stop("farm_house","玉湖小院 · 北屋",O+Vector3(.035,.05,8.326),O+Vector3(.0,1.97,2.51),"走进北屋，可以在堂屋下一局棋，去西书斋画山水，或在东暖阁睡到清晨。")
	h.add_stop("wok_house","柴火灶房 · 葱花饼",O+K+Vector3(0,.05,4.79),O+K+Vector3(0.,1.31,2.63),"推开木门，直走到灶台前。按提示擀面、翻饼，烙一张两面金黄的葱花饼。")
	h.add_stop("yard_build","庭院 · 木作与花圃",O+Vector3(-8.37,.045,6.01),O+Vector3(-8.62,1.0,4.09),"看向木工台按 E，或在院里按 B。选择家具与花木，走到喜欢的位置摆放。可旋转、收回和撤销。")
	h.action("yard_gate",O+Vector3(0.,1.38,END),2.77,"合上院门",_toggle_gate)
	h.action("yard_light",O+Vector3(1.717,1.472,END-.187),1.24,"熄灭院里的灯笼",_garden_light)
	editor=preload("res://scripts/garden.gd").install(self)
	_refresh_lights()
	print("[Orchard] ",catalog.size()," models, ",warm.size()," night lights")

func _materials()->void:
	mats=h.hand.m.duplicate()
	for r in [["brick","random_bricks_thick",.56,"a8b0b6",.21],["worn","weathered_planks",.67,"aa8561",1.],["elm","bark_brown_02",.61,"b99d81",.9],["paving","grey_stone_path",.63,"dddacd",.6],["brickcap","brick_pavement_03",.68,"999fa0",.39]]:
		var mat:=StandardMaterial3D.new()
		var stem:String="res://assets/yard/"+r[1]
		mat.albedo_texture=load(stem+"_Diffuse.jpg")
		mat.uv1_triplanar=true
		mat.uv1_scale=Vector3.ONE*r[2]
		mat.normal_enabled=true
		mat.normal_texture=load(stem+"_nor_gl.jpg")
		mat.normal_scale=.812
		mat.albedo_color=Color(r[3])
		mat.roughness_texture=load(stem+"_Rough.jpg")
		mat.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
		mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mats[r[0]]=mat
	for r in [["tiled","424749",.916],["eave","626661",.757],["honey","e8bc72",.561],["char","211915",.92],["oxblood","7e3021",.67],["ember","db3a18",.7],["flax","ebd5b0",.84],["olive","505829",.87],["reed","767935",.93],["vine","3b582a",.96],["persimmon","d6732f",.76],["umber","6e4326",.87],["dust","574941",.93]]:
		var a:=StandardMaterial3D.new()
		a.albedo_color=Color(r[1])
		a.roughness=r[2]
		mats[r[0]]=a
	for name_ in ["ember","honey"]:
		var a:StandardMaterial3D=mats[name_]
		a.emission_enabled=true
		a.emission=Color("f3340d" if name_=="ember" else "ffbd5d")
		lamps.append(a)

func _planting()->void:
	# Transplant conflicting trees in both levels of detail, keeping colour and scale.
	var moved:=0
	for n in h.world.trees_root.get_children():
		if not n is MultiMeshInstance3D or n.visibility_range_end not in [133.,900.]:continue
		var mm:MultiMesh=n.multimesh
		if not mm.use_colors or mm.instance_count<1:continue
		var p:Vector3=mm.get_instance_transform(0).origin-O
		if absf(p.x)>89. or absf(p.z)>79.:continue
		for i in mm.instance_count:
			var pose:=mm.get_instance_transform(i)
			var q:=pose.origin-O
			if q.x> -17.7 and q.x<17.6 and q.z> -4.145 and q.z<14.02:
				if q.z<4.91 and mm.mesh.get_aabb().size.y>3.:
					pose.origin=O+Vector3(-16.01 if q.x<0. else 16.92,q.y,10.89 if q.x<0. else 9.75)
				else:
					pose.origin.x=O.x+(-18.827 if q.x<0. else 18.854)
				mm.set_instance_transform(i,pose)
				moved+=1
	print("[Orchard] tree LOD moved ",moved)

func _ground()->void:
	patio=ShaderMaterial.new()
	patio.shader=preload("res://shaders/yard_floor.gdshader")
	for r in [["flagstone","flags_n","grey_stone_path"],["packed","packed_n","grass_path_3"],["clover","clover_n","brown_mud_leaves_01"],["bricks","bricks_n","brick_pavement_03"],["rock","rock_n","gravel_floor_02"]]:
		patio.set_shader_parameter(r[0],load("res://assets/yard/"+r[2]+"_Diffuse.jpg"))
		patio.set_shader_parameter(r[1],load("res://assets/yard/"+r[2]+"_nor_gl.jpg"))
	var tile:=PlaneMesh.new()
	tile.size=Vector2(40.,26.3)
	var floor_:=MeshInstance3D.new()
	floor_.position=Vector3(.0,G,6.5)
	floor_.mesh=tile
	floor_.material_override=patio
	floor_.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	floor_.visibility_range_end=305.
	add_child(floor_)
	body(self,Vector3(0.,-.116,4.47),Vector3(36.18,.29,19.47))

func body(parent:Node3D,c:Vector3,d:Vector3,turn:=0.)->StaticBody3D:
	var v:=StaticBody3D.new()
	var s:=CollisionShape3D.new()
	var b:=BoxShape3D.new()
	b.size=d
	s.shape=b
	v.position=c
	v.rotation.y=turn
	v.add_child(s)
	parent.add_child(v)
	return v

func mesh(g:Geo,parent:Node3D,title:String,far:=97.)->MeshInstance3D:
	var mi:=g.commit(parent,title)
	if mi:
		mi.visibility_range_end=far
		mi.visibility_range_end_margin=far*.104
	return mi

func model(parent:Node3D,key:String,pt:Vector3,scale_height:float,turn:=0.,single:=-1,reach:=48.)->Node3D:
	var source:=key if "/" in key else "yard/"+key
	if not catalog.has(source):catalog[source]=load("res://assets/"+source+".glb")
	var pivot:=Node3D.new()
	parent.add_child(pivot)
	var obj:Node3D=catalog[source].instantiate()
	pivot.add_child(obj)
	var found:=false
	var box:=AABB()
	var pieces:=obj.find_children("*","MeshInstance3D",true,false)
	for i in pieces.size():
		var part:MeshInstance3D=pieces[i]
		if single>=0 and i!=single%pieces.size():
			part.free()
			continue
		var d:Transform3D=part.transform
		var ancestor:=part.get_parent()
		while ancestor!=pivot:
			d=ancestor.transform*d
			ancestor=ancestor.get_parent()
		var local:AABB=d*part.mesh.get_aabb()
		box=box.merge(local) if found else local
		found=true
		part.visibility_range_end=reach
		part.visibility_range_end_margin=reach*.13
		if ("fern_02" in source or "habitat_plants/" in source) and h.world.has_node("Habitat"):h.world.get_node("Habitat").apply_to(part)
	var origin:=box.get_center()
	origin.y=box.position.y
	obj.position-=origin
	pivot.position=pt
	pivot.scale=Vector3.ONE*(scale_height/maxf(.001,box.size.y))
	pivot.rotation.y=turn
	pivot.set_meta("span",box.size*pivot.scale)
	return pivot

func lamp(parent:Node3D,pos:Vector3,reach:float,strength:float,color:="ffc280")->OmniLight3D:
	var l:=OmniLight3D.new()
	l.position=pos
	l.omni_range=reach
	l.light_color=Color(color)
	l.omni_attenuation=1.534
	l.distance_fade_enabled=true
	l.distance_fade_begin=29.
	l.distance_fade_length=16.
	l.set_meta("watts",strength)
	parent.add_child(l)
	warm.append(l)
	return l

func _refresh_lights()->void:
	var hour:float=h.main.daylight.hour
	var strength:=1.-smoothstep(5.68,7.21,hour)+smoothstep(16.77,18.79,hour)
	strength=lerpf(.065,1.,strength) if garden_on else 0.
	if absf(lamp_level-strength)<.008:return
	lamp_level=strength
	for l in warm:
		if is_instance_valid(l):
			l.light_energy=float(l.get_meta("watts"))*strength
			l.visible=strength>.012
	for a in lamps:a.emission_energy_multiplier=1.46*strength

func _garden_light()->String:
	garden_on=not garden_on
	h.label("yard_light","熄灭院里的灯笼" if garden_on else "点亮院里的灯笼")
	h.sound("click",O+Vector3(1.711,1.5,END))
	_refresh_lights()
	return ""

func _process(_dt:float)->void:
	if prev_weather!=h.world.weather:
		prev_weather=h.world.weather
		patio.set_shader_parameter("wet",[0.,.04,.72,.97][prev_weather])
	if h.player.global_position.distance_squared_to(O)<40000.:_refresh_lights()

func _fence()->void:
	var g:=Geo.new(mats)
	for row in [[Vector3(0,0,-5.31),36.44,0.,1.73],[Vector3(-W,0,4.37),19.72,PI*.5,1.572],[Vector3(W,0,4.37),19.72,PI*.5,1.47],[Vector3(-10.05,0.,END),16.2,0.,.572],[Vector3(10.05,0.,END),16.2,0.,.572]]:
		var p:Vector3=row[0]
		var span:float=row[1]
		var y:float=row[3]
		g.push_tr(p,row[2])
		g.box("brick",Vector3(span,y,.289),Vector3(0,y*.5,0))
		g.box("paving",Vector3(span,.175,.33),Vector3(0,.109,0))
		g.box("brickcap",Vector3(span,.074,.402),Vector3(0,y+.019,0))
		var count:=ceili(span/3.43)
		for j in count+1:
			var x:=span*(float(j)/count-.5)
			g.box("brick",Vector3(.41,y+.287,.41),Vector3(x,y*.5+.141,0))
			g.box("paving",Vector3(.472,.083,.475),Vector3(x,y+.294,0))
			g.box("eave",Vector3(.348,.064,.391),Vector3(x,y+.353,0))
			if y<1.:
				g.box("worn",Vector3(.106,1.421,.11),Vector3(x,.793,0))
				g.box("hard",Vector3(.167,.037,.164),Vector3(x,1.512,0))
		for dir in [-1.,1.]:
			if y>1.:
				g.box("eave",Vector3(span,.047,.284),Vector3(0,y+.095,dir*.115),0.,dir*.314)
				for i in ceili(span/.167):
					var x:=i*.167-span*.5+.03
					g.cyl_between("tiled",Vector3(x,y+.147,0),Vector3(x,y+.066,dir*.281),.034,8)
			else:
				g.box("hard",Vector3(span,.082,.088),Vector3(0,1.071+dir*.328,0.))
		if y<1.:
			for i in ceili(span/.105):
				var x:=.105*i-span*.5
				g.cyl_between("pine",Vector3(x,.638,0.),Vector3(x+.102,1.426,0.),.018,7)
		g.pop()
		body(self,p+Vector3.UP*y*.5,Vector3(span,maxf(y,1.5),.342),row[2])
	mesh(g,self,"GreyBoundary",177.)

func _gate()->void:
	var g:=Geo.new(mats)
	g.push_tr(Vector3(0.,0.,END))
	for s in [-1.,1.]:
		var x:float=s*1.694
		g.box("brick",Vector3(.604,2.997,.833),Vector3(x,1.51,0))
		g.box("paving",Vector3(.715,.428,.927),Vector3(x,.202,0))
		g.box("tiled",Vector3(.742,.097,.913),Vector3(x,2.649,0))
		for front in [-1.,1.]:
			g.box("hard",Vector3(.278,2.341,.131),Vector3(x,1.527,front*.417))
			g.box("oxblood",Vector3(.229,2.023,.028),Vector3(x,1.53,front*.494))
			h.world._label(self,"满院春风花自好" if front*s>0 else "一湖烟水客常来",Vector3(x,1.54,END+front*.519),.155,Color("ffda93"),"serif_bold",0. if front>0 else PI).text="\n".join(("满院春风花自好" if front*s>0 else "一湖烟水客常来").split(""))
			for z in [.514,.649,.782]:
				g.cyl_between("pine",Vector3(x,2.852,front*(z-.23)),Vector3(x,2.711,front*z),.066,9)
		body(self,Vector3(x,1.405,END),Vector3(.688,2.91,.872))
		var leaf:=Node3D.new()
		leaf.position=Vector3(s*1.396,G,END-.057)
		add_child(leaf)
		var dg:=Geo.new(mats)
		dg.push_tr(Vector3(-s*.691,0,0))
		for j in 8:dg.box("worn",Vector3(.17,2.519,.078),Vector3((j-3.5)*.172,1.308,0))
		for k in [-1.,1.]:
			dg.box("hard",Vector3(.125,2.51,.106),Vector3(.625*k,1.31,0))
			for yy in [.334,1.192,2.293]:
				dg.box("hard",Vector3(1.366,.124,.108),Vector3(0,yy,0.))
				for j in 5:dg.sphere("zinc",.027,Vector3((j-2)*.285,yy,.052*k),1.,8,5)
			dg.cyl_between("cast",Vector3(-s*.416,1.448,.032*k),Vector3(-s*.416,1.448,.073*k),.106,18)
			dg.torus("brass",.081,.014,Vector3(-s*.416,1.374,.084*k),Basis(Vector3.RIGHT,PI*.5),18,7)
		dg.pop()
		mesh(dg,leaf,"Hinged")
		leaf.rotation.y=s*PI*.49
		gate_posts.append(leaf)
		_lantern(g,Vector3(.998*s,2.492,.679),.884)
		lamp(self,Vector3(1.146*s,2.19,END+.731),3.66,1.74)
	g.box("hard",Vector3(4.815,.312,1.278),Vector3(0.,2.848,0.))
	for side in [-1.,1.]:
		g.box("hard",Vector3(1.832,.48,.079),Vector3(0.,2.927,side*.688))
		g.box("felt",Vector3(1.735,.404,.041),Vector3(0.,2.93,side*.73))
		h.world._label(self,"玉 湖 小 院",Vector3(0.,2.931,END+side*.755),.237,Color("fcdfa4"),"serif_bold",0. if side>0 else PI)
		g.box("eave",Vector3(4.988,.116,1.169),Vector3(0.,3.192,side*.503),0.,side*.321)
		for i in range(-21,22):
			var x:=i*.116
			g.cyl_between("tiled",Vector3(x,3.437,0.),Vector3(x,3.084,side*1.103),.057,10)
			g.cyl_between("eave",Vector3(x,3.083,side*1.098),Vector3(x,3.073,side*1.126),.058,12)
			if i%2==0:g.cyl_between("hard",Vector3(x,3.018,side*.661),Vector3(x,2.949,side*1.037),.043,9)
	g.cyl_between("tiled",Vector3(-2.56,3.485,0),Vector3(2.56,3.485,0),.107,14)
	g.box("cast",Vector3(.108,.156,.058),Vector3(1.69,1.49,-.508))
	g.box("brass",Vector3(.056,.083,.057),Vector3(1.69,1.49,-.537))
	g.pop()
	mesh(g,self,"MoonGate",164.)
	door=body(self,Vector3(0.,1.34,END),Vector3(2.83,2.53,.12))
	door.collision_layer=0
	for s in [-1.,1.]:body(self,Vector3(1.411*s,1.316,END+.659),Vector3(.125,2.51,1.334)).add_to_group("gate_swing")
	body(self,Vector3(0.,2.976,END),Vector3(4.1,.617,1.785))
	lamp(self,Vector3(0,2.29,END-.733),4.89,1.614)

func _lantern(g:Geo,p:Vector3,k:float)->void:
	g.push_tr(p)
	g.cyl("cast",.009,.009,.555*k,Vector3.UP*.27*k,7)
	g.blob("ember",Vector3.ZERO,Vector3(.276,.311,.276)*k,22,12)
	for i in 14:
		var d:=Vector3(cos(TAU*i/14.),0,sin(TAU*i/14.))
		for j in range(-3,3):
			var a:=j*.377
			g.cyl_between("honey",(d*.276*cos(a)+Vector3.UP*.311*sin(a))*k,(d*.276*cos(a+.377)+Vector3.UP*.311*sin(a+.377))*k,.0042,5)
	for sign_ in [-1.,1.]:
		g.cyl("honey",.117*k,.117*k,.044*k,Vector3.UP*(sign_*.292-.022)*k,16)
	g.cyl("brass",.045*k,.061*k,.072*k,Vector3.DOWN*.378*k,12)
	for j in range(7):
		var side:=Vector3(cos(j*.898)*.041,-.017*sin(j),sin(j*.898)*.041)
		g.cyl_between("ember",Vector3.DOWN*.357*k,(Vector3.DOWN*.618+side)*k,.01*k,6)
	g.pop()

func _toggle_gate()->String:
	if gate_busy:return ""
	var p:Vector3=h.player.position-O
	if absf(p.x)<1.964 and absf(p.z-END)<1.77:return "请退后两步，给门扇留些位置"
	gate_open=not gate_open
	gate_busy=true
	h.sound("door",O+Vector3(0.,1.3,END))
	var tw:=create_tween().set_parallel(true)
	for i in 2:
		tw.tween_property(gate_posts[i],"rotation:y",(i*2-1)*PI*.49 if gate_open else 0.,.87).set_trans(Tween.TRANS_SINE)
	tw.chain().tween_callback(_gate_done)
	return ""

func _gate_done()->void:
	gate_busy=false
	var p:Vector3=h.player.position-O
	if not gate_open and absf(p.x)<1.584 and absf(p.z-END)<.81:
		gate_open=true
		for i in 2:gate_posts[i].rotation.y=(i*2-1)*PI*.49
	door.collision_layer=0 if gate_open else 1
	for node in get_tree().get_nodes_in_group("gate_swing"):node.collision_layer=1 if gate_open else 0
	h.label("yard_gate","合上院门" if gate_open else "推开院门")

func _landscape()->void:
	var g:=Geo.new(mats)
	# Soft borders of low shrubs, moss-stained field stones and orchard plants.
	for i in 4:
		var side:=1. if i%2==0 else -1.
		var count:=31 if i<2 else 27
		for j in count:
			var point:=Vector3(side*rng.randf_range(17.18,17.72),G-.041,rng.randf_range(-4.55,13.439))
			if i>1:point=Vector3(side*rng.randf_range(2.34,17.636),G-.046,rng.randf_range(13.314,13.94))
			var size:=rng.randf_range(.189,.427)
			if j%4==0:
				var rock:=model(self,"rock_moss_set_01",point-Vector3.UP*.093,size,rng.randf_range(-PI,PI),rng.randi_range(0,5),39.)
				rock.scale.z*=.8
			elif j%3==0:model(self,"furniture/flower_gazania",point,size,rng.randf_range(.0,6.),j%8,29.)
			else:model(self,"detail/fern_02",point,rng.randf_range(.25,.717),rng.randf_range(.0,6.),j%3,37.)
	# Mark the ends of the gate and the corners of the home with paired pots.
	for p:Vector3 in [Vector3(-2.346,G,14.621),Vector3(2.397,G,14.666),Vector3(4.49,G,4.415),Vector3(9.195,G,4.607),Vector3(-6.467,G,4.32),Vector3(15.612,G,4.532)]:
		var k:=rng.randf_range(.379,.623)
		model(self,"detail/planter_pot_clay",p,k,1.13,0)
		for j in 5:
			var a:=j*TAU/5.
			model(self,"furniture/flower_gazania",p+Vector3(.22*cos(a),.83,.21*sin(a))*k,k*rng.randf_range(.54,.86),a,j,26.)
		body(self,p+Vector3.UP*k*.453,Vector3(.45,k,.45))
	for i in 16:
		var x:=rng.randf_range(2.571,16.524)*(1. if i%2==0 else -1.)
		var pos:=Vector3(x,-.047,rng.randf_range(14.44,15.11))
		model(self,"habitat_plants/shrub_02",pos,rng.randf_range(.41,.944),x,i%3)
	# Grape pergola over an old stone table on the western side.
	var orchard:=Vector3(-12.96,0,1.079)
	g.push_tr(orchard)
	for s in [-1.,1.]:
		for t in [-1.,1.]:
			var base:=Vector3(s*2.039,.0,t*2.)
			g.cyl("worn",.082,.106,2.794,base,16)
			g.cyl("paving",.154,.177,.329,base,12)
			body(self,orchard+base+Vector3.UP*1.35,Vector3(.272,2.7,.272))
			for i in 4:g.torus("rope",.094,.012,base+Vector3.UP*(2.42+.029*i),Basis.IDENTITY,12,5)
			g.cyl_between("worn",base+Vector3(0,1.843,0),base+Vector3(-s*.733,2.667,0),.048,10)
		g.box("worn",Vector3(4.808,.161,.151),Vector3(0,2.593,2.*s))
		g.box("oak",Vector3(.124,.118,4.74),Vector3(s*2.04,2.715,0))
	for i in 16:
		var x:=(i-7.5)*.29
		g.box("pine",Vector3(.064,.086,4.713),Vector3(x,2.713,0))
		for j in 4:
			var pos:=Vector3(x,2.81,-1.79+j*1.14+rng.randf_range(-.14,.14))
			var end:=pos+Vector3(rng.randf_range(-.27,.27),rng.randf_range(-.339,.088),1.01)
			g.cyl_between("elm",pos,end,.017,7)
			for k in 7:
				var leaf:=pos.lerp(end,k/7.)+Vector3(rng.randf_range(-.248,.248),rng.randf_range(-.071,.164),0.)
				g.push_tr(leaf,rng.randf_range(-.87,.87),rng.randf_range(-.528,.512),rng.randf_range(-.628,.862))
				g.blob(["vine","olive","reed"][rng.randi_range(0,2)],Vector3.ZERO,Vector3(.136,.011,.183),8,4)
				g.pop()
			if rng.randf()<.229:
				for k in 15:
					var r:=.069-.0028*k
					g.sphere("clay" if k%3 else "umber",.032,end+Vector3(r*cos(k*2.4),-.018*k,r*sin(k*2.4)),1.2,7,4)
	g.cyl("paving",.182,.246,.707,Vector3(0,G,0),24)
	g.cyl("brickcap",.724,.733,.123,Vector3(0,.699,0),48)
	body(self,orchard+Vector3.UP*.416,Vector3(1.3,.813,1.3))
	for i in 4:
		var phi:=TAU*i/4.+.24
		var pos:=Vector3(cos(phi)*1.187,G,sin(phi)*1.187)
		g.cyl("paving",.156,.173,.412,pos,16)
		g.cyl("paving",.221,.219,.078,pos+Vector3.UP*.404,21)
		body(self,orchard+pos+Vector3.UP*.24,Vector3(.414,.477,.414))
	g.pop()
	model(self,"wok_props/wooden_bowl_01",orchard+Vector3(0,.822,0),.134)
	for i in 6:
		var a:=TAU*i/6.
		model(self,"wok_props/food_apple_01",orchard+Vector3(cos(a)*.103,.877,sin(a)*.103),.106,a)
	model(self,"wok_props/food_pears_asian_01",orchard+Vector3(.021,.932,.017),.139,.3)
	h.action("yard_rest",O+orchard+Vector3(0.,.87,.19),2.61,"在葡萄架下歇脚",func():
		h.sit(O+orchard+Vector3(-1.173,1.296,-.297),O+Vector3(-3.34,.989,7.813))
		return "")
	for i in 3:
		_lantern(g,orchard+Vector3(-1.68+i*1.68,2.273,1.961),.643)
	lamp(self,orchard+Vector3(.13,2.077,.39),4.99,1.562)
	# Chopped firewood and a cluster of yard tools against the east wall.
	model(self,"wooden_ladder_02",Vector3(17.187,G,-.768),1.88,-PI*.5)
	body(self,Vector3(17.239,.86,-.77),Vector3(.571,1.71,1.08))
	for j in 4:
		for i in (9-j):
			var z:=1.16+(i+j*.5)*.236
			var y:=.142+.202*j
			var x:=17.173+rng.randf_range(-.13,.13)
			g.cyl_between("elm",Vector3(x,y,z),Vector3(17.802,y,z),.115,11)
			g.cyl_between("oak",Vector3(x-.006,y,z),Vector3(x,y,z),.093,11)
	body(self,Vector3(17.471,.469,2.163),Vector3(.796,.847,2.312))
	model(self,"habitat_plants/tree_stump_02",Vector3(16.946,G,4.19),.551,.83)
	var axe:=model(self,"wooden_axe_02",Vector3(16.974,.425,4.14),.796,-1.833)
	axe.rotation.z=-.322
	mesh(g,self,"Courtyard",94.)

func _worktable()->void:
	var g:=Geo.new(mats)
	var p:=Vector3(-8.610,G,4.041)
	g.push_tr(p)
	for i in range(4):g.box("worn",Vector3(1.94,.099,.177),Vector3(0,.807,(i-1.5)*.182))
	for s in [-1.,1.]:
		g.box("oak",Vector3(1.841,.105,.079),Vector3(0,.674,.243*s))
		g.box("pine",Vector3(.106,.094,.655),Vector3(.763*s,.341,0.))
		for d in [-1.,1.]:
			g.box("hard",Vector3(.099,.784,.104),Vector3(.765*s,.372,.247*d))
		g.box("oak",Vector3(.064,1.106,.063),Vector3(.865*s,1.226,-.302))
	g.box("worn",Vector3(1.822,.363,.077),Vector3(0,1.581,-.316))
	g.box("felt",Vector3(1.753,.311,.011),Vector3(0,1.581,-.27))
	g.box("pine",Vector3(1.7,.051,.43),Vector3(0,.389,0.))
	g.box("parchment",Vector3(.654,.002,.483),Vector3(-.05,.861,.047),.071)
	for i in 3:g.cyl_between("parchment",Vector3(-.81+i*.074,.908,-.263),Vector3(-.81+i*.074,.908,.255),.036,14)
	for i in 4:
		g.box("felt",Vector3(.47,.003,.006),Vector3(-.056,.864,.221-.117*i))
		g.box("felt",Vector3(.006,.003,.354),Vector3(-.291+i*.156,.864,.043))
	g.pop()
	mesh(g,self,"Joinery")
	h.world._label(self,"木 作    ·    营 造 庭 院",p+Vector3(0,1.589,-.252),.139,Color("ecd6a9"),"serif_bold",0.)
	model(self,"wooden_lantern_01",p+Vector3(-.458,.856,-.157),.52)
	model(self,"garden_gloves_01",p+Vector3(.624,.856,.111),.077,.384)
	model(self,"watering_can_metal_01",p+Vector3(.648,.421,-.038),.253,-1.358)
	model(self,"wooden_bucket_02",p+Vector3(-1.313,.0,.04),.492)
	var tool:=model(self,"wooden_hammer_01",p+Vector3(.36,.872,-.088),.365,.1)
	tool.rotation.x=PI*.5
	bench_lamp=lamp(self,p+Vector3(-.483,1.244,.075),2.7,1.124)
	body(self,p+Vector3(0,.456,.0),Vector3(1.97,.911,.725))
	h.action("yard_shop",O+p+Vector3(.0,1.11,.16),2.25,"布置自己的庭院",_start_editor)

func _start_editor()->String:
	if editor:editor.start()
	return ""
