extends Node3D
## Reuse the tile, wood, planting and optics kits of the western mountains.
const U:=Vector3.UP
var h
var n
var alpine:=Node3D.new()
var rng:=RandomNumberGenerator.new()
var signs=preload("res://scripts/west_path.gd").new()

func install(host)->void:
	h=host
	n=h.world.north
	name="HuaiRidge"
	rng.seed=90624
	get_parent().add_child(alpine)
	alpine.name="Meadow"
	signs.h=h
	signs.y=h.yard
	signs.paint=h.yard.mats.duplicate()
	signs.paint["walnut"]=signs.paint.worn
	add_child(signs)
	for item in [[-1035.8,-9430.,0.,"槐溪村  ↑","南坡梯田"],[-1027.6,-9729.,0.,"听泉桥  ↑","山果棚  ↓"],
		[-1067.5,-10133.,0.,"松间驿  ↖","槐溪村  ↓"],[-1220.6,-10299.,-.5,"云岫台  ↑","听泉桥  ↓"],
		[-1123.4,-10522.,.07,"云 岫 台","观景镜  ↘"],[-3871.6,-9790.,PI,"海坨山  ↑","山顶草甸"],
		[-3216.,-9172.,-2.12,"海 坨 山","山谷营地  ↓"]]:
		signs._sign(_at(Vector2(item[0],item[1])),item[2],item[3],item[4])
		if item[0]< -2000.:signs.get_child(-1).reparent(alpine)
	_shelter()
	_watch()
	_plant(n.valley,817,2045)
	_plant(n.alpine,142,n.alpine.size()-5)
	_meadow()
	# The alpine trail has separate visibility from the village.
	h.highlands.areas.append([alpine,Vector2(-3600,-9550),1060.])

func _at(q:Vector2)->Vector3:
	return Vector3(q.x,n.height(q.x,q.y),q.y)

func _shelter()->void:
	var a:=preload("res://scripts/west_hamlet.gd").new()
	a.position=Vector3(-1232.4,141.,-10300.4)
	a.name="PineShelter"
	add_child(a)
	a.set_process(false)
	for unused in [a.kettle,a.tea_level,a.stream,a.wheel,a.flour,a.reel,a.rope,a.pail]:unused.free()
	a.hub=h
	a.yard=h.yard
	a.rng.seed=1926
	a.m=get_parent().get_node("Huaixi").kit.m
	a.add_child(a.bodies)
	a.g=Geo.new(a.m)
	a.d=Geo.new(a.m)
	a.sh=Geo.new(a.m)
	a._roof(3.76,2.88,1.33,3.1)
	a.g.box("brickcap",Vector3(6.2,.15,4.72),Vector3(0,.002,0))
	h.yard.body(a,Vector3(0,-.028,0),Vector3(6.2,.202,4.72))
	for b:float in [-1.,1.]:
		var z:=b*2.06
		a.g.box("lath",Vector3(5.97,.24,.19),Vector3(0,2.59,z))
		for x:float in [-2.79,.0,2.79]:
			a._pier(x,z,2.86)
			h.yard.body(a,Vector3(x,1.21,z),Vector3(.32,2.6,.32))
			for side:float in [-1.,1.]:
				if absf(x+side)<3.:
					a.g.cyl_between("post",Vector3(x,2.06,z),Vector3(x+side*.61,2.51,z),.076,7)
		a.g.box("post",Vector3(.17,.23,4.58),Vector3(2.79*b,2.65,0))
		h.yard.model(a,"painted_wooden_bench",Vector3(-1.39,.081,z*.79),.94,PI if b>0 else 0.,-1,92.)
		h.yard.body(a,Vector3(-1.39,.39,z*.79),Vector3(2.01,.7,.65))
	a._group("MountainPavilion",360.,94.)
	a.g=null
	a.d=null
	a.sh=null
	var lamp:Label3D=h.world._label(a,"松  间  驿",Vector3(2.894,2.63,0.),.178,Color("ffdda2"),"sans_medium")
	lamp.rotation.y=PI*.5
	lamp.visibility_range_end=42.
	h.yard.model(a,"wooden_bucket_02",Vector3(2.31,.078,-1.73),.48,.56,-1,44.)
	h.yard.model(a,"wooden_crate_02",Vector3(-2.28,.078,-.27),.64,.16,-1,49.)
	var seat:=a.to_global(Vector3(-1.39,.62,-1.62))
	h.action("ne_tea",seat,2.62,"坐在松间驿歇脚",func():h.sit(seat+U*.72,seat+Vector3(4,0,7)))

func _watch()->void:
	var peak:=preload("res://scripts/west_watch.gd").new()
	peak.h=h
	peak.ground=n
	peak.name="CloudLookout"
	peak.position=Vector3(-1128.6,226.09,-10513.95)
	peak.rotation.y=PI
	add_child(peak)
	peak.m=h.world.west.get_node("YingbeiRidge").m
	var g:=Geo.new(peak.m)
	var trim:=Geo.new(peak.m)
	for i in 30:
		g.box(["pine_a","pine_b","pine_c"][i%3],Vector3(11.1,.146,.241),Vector3(0,-.073,-2.89+.25*i))
	peak._solid(Vector3(0,-.081,.735),Vector3(11.1,.16,7.5))
	peak._fence(g,trim,Vector3(-5.45,0,-2.86),Vector3(5.45,0,-2.86))
	peak._fence(g,trim,Vector3(5.45,0,-2.86),Vector3(5.45,0,3.84))
	peak._scope(g,trim,"ne_scope")
	peak._windsock(g,trim)
	peak._eagle()
	peak._motion()
	g.commit(peak,"CloudTerrace").visibility_range_end=351.
	trim.commit(peak,"CableRail").visibility_range_end=96.

func _plant(route:PackedVector2Array,start:int,end:int)->void:
	for i in range(start,end,6):
		var q:=route[i]
		var side:=(route[i+1]-route[i]).normalized().orthogonal()*(1. if rng.randf()<.5 else -1.)
		q+=side*rng.randf_range(2.78,9.7)
		if n.valley_distance(q)<2.38 or absf(q.y+10300.)<16. and absf(q.x+1224.)<16.:continue
		if q.x< -2000. and q.distance_to(Vector2(-3220,-9172))<128.:continue
		if q.y< -10500. or q.x> -2000. and q.y> -10152.:continue
		var p:=_at(q)
		var root:=alpine if q.x< -2000. else self
		if i%5==0:
			h.yard.model(root,"rock_moss_set_01",p-U*.12,rng.randf_range(.37,1.39),rng.randf()*TAU,i,68.)
		elif i%5==1:
			h.yard.model(root,"shrub_03",p-U*.093,rng.randf_range(.66,1.5),rng.randf()*TAU,-1,65.)
		else:
			var stock:Array=h.world.west.library.get_meta(["pine","round","juniper","pine","maple"][i%5])
			var tree:=MeshInstance3D.new()
			tree.mesh=stock[i%stock.size()][1 if i%4 else 0]
			var s:=rng.randf_range(6.44,13.9)/tree.mesh.get_aabb().size.y
			tree.transform=Transform3D(Basis(U,rng.randf()*TAU).scaled(Vector3.ONE*s),p-U*.265)
			tree.visibility_range_end=235.
			tree.visibility_range_end_margin=18.
			root.add_child(tree)

func _meadow()->void:
	# Small clusters use the same wind, seasonal tint and normal maps as the valleys.
	var forms:Array=h.world.get_node("Habitat").forms
	var blocks:={}
	var crown:=Vector2(-3220,-9172)
	for j in 864:
		var center:=crown+Vector2.from_angle(j*2.399963)*sqrt((j+1.)/864.)*118.
		if j<130:center=crown+Vector2.from_angle(j*2.399963)*sqrt((j+1.)/131.)*23.
		if j%19==0 and n.valley_distance(center)>3.7:
			h.yard.model(alpine,"rock_moss_set_01",_at(center)-U*.13,rng.randf_range(.49,1.75),rng.randf()*TAU,j,86.)
		var type:int=[0,1,0,1,1,5,0,1,6][j%9]
		for k in 20:
			var q:=center+Vector2.from_angle(k*2.39996)*sqrt((k+1.)/20.)*rng.randf_range(1.51,6.4)
			if n.valley_distance(q)<1.73:continue
			var id:=Vector3i(floori(q.x/28.),floori(q.y/28.),type)
			if not blocks.has(id):blocks[id]=[]
			var model:Array=forms[type]
			var s:float=rng.randf_range(.75,1.59)*(.45 if type in [5,6] else 1.)/model[2]
			var b:=Basis(U,rng.randf()*TAU).scaled(Vector3.ONE*s)
			blocks[id].append(Transform3D(b,_at(q)-U*.051-b*model[3]))
	for id:Vector3i in blocks:
		var model:Array=forms[id.z]
		var data:Array=blocks[id]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=model[0]
		mm.use_custom_data=true
		mm.instance_count=data.size()
		for i in data.size():
			mm.set_instance_transform(i,data[i])
			mm.set_instance_custom_data(i,Color(rng.randf_range(.78,1.09),rng.randf(),1.,1.))
		var mi:=MultiMeshInstance3D.new()
		mi.multimesh=mm
		mi.material_override=model[1]
		mi.visibility_range_end=61.
		mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		alpine.add_child(mi)
