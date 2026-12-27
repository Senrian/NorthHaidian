extends SceneTree
## Isolated checks for the five viewpoints, path in both directions, lift
## landings, shelter and midway spur. No rendering or import required.

const Hill=preload("res://scripts/hill.gd")
var hill:=Hill.new()
var body:=CharacterBody3D.new()
var failures:=0

class Forest extends Node:
	var trees:=0
	var light:={"weather":0}
	func tree(_p:Vector3,_h:float,_kind:int)->void:trees+=1

func _initialize()->void:call_deferred("_run")

func check(ok:bool,what:String)->void:
	if not ok:
		printerr("[Nanshan] failed ",what)
		failures+=1

func setup()->void:
	var col:=CollisionShape3D.new()
	var cap:=CapsuleShape3D.new()
	cap.radius=.34
	cap.height=1.78
	col.shape=cap
	col.position=Vector3.UP*.89
	body.add_child(col)
	body.floor_snap_length=.53
	body.floor_max_angle=deg_to_rad(55.)
	body.floor_constant_speed=true
	body.safe_margin=.005
	body.max_slides=7
	root.add_child(body)
	var level:=StaticBody3D.new()
	var tile:=CollisionShape3D.new()
	var cuboid:=BoxShape3D.new()
	cuboid.size=Vector3(600.,.61,170.)
	tile.shape=cuboid
	tile.position=Vector3(400.,41.695,1085.)
	level.add_child(tile)
	root.add_child(level)

func advance(dir:Vector3)->void:
	var v:=body.velocity
	v.x=move_toward(v.x,dir.x*4.31,4.31*.1)
	v.z=move_toward(v.z,dir.z*4.31,4.31*.1)
	if not body.is_on_floor():v.y=maxf(-41.,v.y-22./60.)
	elif v.y<=0.:v.y=-.3
	body.velocity=v
	body.move_and_slide()

func arrive(p:Vector3)->void:
	body.position=p+Vector3.UP*.082
	body.velocity=Vector3.ZERO
	for i in 35:advance(Vector3.ZERO)

func travel(p:Vector3,description:String)->void:
	for i in 320:
		var v:=p-body.position
		v.y=0.
		if v.length()<.18:break
		advance(v.normalized())
	for i in 23:advance(Vector3.ZERO)
	check(body.is_on_floor() and body.position.distance_to(p)<.61,"%s reached %s goal %s"%[description,body.position,p])

func route(reverse:bool)->void:
	var k:=478 if reverse else 0
	arrive(hill.points[k]+Vector3.UP*.192)
	var step:=0
	var stuck:=0
	var error:=.0
	for i in 24000:
		var target:=hill.points[k]
		var v:=target-body.position
		v.y=0.
		if v.length()<.57:
			k+=-1 if reverse else 1
			if k<0 or k>=479:break
			stuck=0
			target=hill.points[k]
			v=target-body.position
			v.y=0.
		var distance:=body.position.distance_to(target)
		error=maxf(error,distance)
		step+=1
		stuck+=1
		if stuck>145:break
		advance(v.normalized())
	check(k<0 or k>=479,"route stopped at %s leg %d"%[body.position,k])
	print("[Nanshan] ",step," physics steps, leg ",k," end ",body.position," max distance to waypoint ",snappedf(error,.01))

func _run()->void:
	setup()
	var woods:=Forest.new()
	root.add_child(woods)
	root.add_child(hill)
	var t:=Time.get_ticks_msec()
	hill.build(woods)
	hill.update_time(14.,0.)
	woods.light.weather=2
	hill.update_time(21.,1.)
	var mesh_count:=0
	var unlimited:=0
	var triangles:=0
	var infinite:=0
	for obj in hill.get_children():
		var m:Mesh
		var copies:=1
		if obj is MeshInstance3D:m=obj.mesh
		elif obj is MultiMeshInstance3D:
			copies=obj.multimesh.instance_count
			m=obj.multimesh.mesh
		if not m:continue
		mesh_count+=1
		if obj.visibility_range_end<=.0:unlimited+=1
		for k in m.get_surface_count():
			var data:=m.surface_get_arrays(k)
			var indices:int=data[Mesh.ARRAY_INDEX].size() if data[Mesh.ARRAY_INDEX]!=null else data[Mesh.ARRAY_VERTEX].size()
			var cost:=copies*roundi(indices/3.)
			triangles+=cost
			if obj.visibility_range_end<=.0:infinite+=cost
	print("[Nanshan] ",Time.get_ticks_msec()-t," ms, ",woods.trees," trees, ",mesh_count," batches (",unlimited," unlimited), ",triangles," triangles before LOD; ",infinite," unlimited")
	check(hill.points.size()==479,"point count")
	check(hill.stops().size()==5,"saved viewpoints")
	check(hill.stones.shader.get_shader_uniform_list().size()>0,"stone shader")
	await physics_frame
	await physics_frame
	for site in hill.stops():
		arrive(site.pos)
		print("[Nanshan] ",site.name," ",body.position)
		check(body.position.distance_to(site.pos)<.324 and body.is_on_floor(),"arrival "+site.name)
	for i in 2:
		arrive(hill.skyway[i])
		check(not hill.hint(body.position).is_empty(),"lift prompt")
		hill.interact(body.position)
		check(hill.teleport==hill.skyway[1-i],"lift exit")
	arrive(hill.stops()[0].pos)
	travel(hill.points[0],"entry onto path")
	arrive(hill.stops()[4].pos)
	check(body.position.distance_to(hill.points[478])<8.,"descent can start from platform stop")
	travel(hill.points[478],"leave summit platform")
	arrive(hill.stops()[1].pos)
	travel(hill.skyway[1],"rooftop return")
	arrive(hill.stops()[3].pos)
	travel(hill.points[310],"leave mid-height lookout")
	travel(hill.stops()[3].pos,"reach mid-height lookout")
	arrive(hill.points[151]+Vector3.UP*.166)
	travel(hill.places.shelter-(hill.places.shelter-hill.points[151]).normalized()*1.156,"shelter")
	check(not hill.hint(body.position).is_empty(),"tea prompt")
	travel(hill.points[151],"leave shelter")
	arrive(hill.points[6]+Vector3.UP*.154)
	travel(hill.places.TEA+Vector3.RIGHT*2.486,"teahouse")
	route(false)
	route(true)
	print("[Nanshan] ",failures," failures")
	quit(0 if failures==0 else 1)
