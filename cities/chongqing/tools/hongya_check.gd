extends SceneTree
## Run from anywhere with Godot --headless --path game --script <absolute path>
## No street scene, screen capture, or external assets are required for this check.
var district
var actor:=CharacterBody3D.new()
var space:PhysicsDirectSpaceState3D
var tests:=0
var failures:=0

func _initialize()->void:
	call_deferred("_run")

func check(ok:bool,message:String)->void:
	tests+=1
	if ok:return
	failures+=1
	if failures<25:printerr("FAIL ",message)

func _ground(p:Vector3,message:String)->void:
	var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.88,p-Vector3.UP*.29)
	var result:=space.intersect_ray(ray)
	var hit:Vector3=result.get("position",Vector3.INF)
	check(absf(hit.y-p.y)<.066,"%s at %s hit %s"%[message,p,hit])
	var cap:=CapsuleShape3D.new()
	cap.radius=.34
	cap.height=1.78
	var probe:=PhysicsShapeQueryParameters3D.new()
	probe.shape=cap
	probe.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*.961)
	check(space.intersect_shape(probe).is_empty(),"%s obstructed at %s"%[message,p])

func _walk(start:Vector3,targets:Array,label:String)->void:
	actor.position=start+Vector3.UP*.018
	actor.velocity=Vector3.ZERO
	var idx:=0
	for target:Vector3 in targets:
		idx+=1
		var steps:=ceili((actor.position.distance_to(target)+1.)*37.)+28
		var last:=actor.position
		for i:int in steps:
			var dir:=target-actor.position
			dir.y=0.
			if dir.length()<.092:break
			var vel:=dir.normalized()*4.2
			vel.y=-.3 if actor.is_on_floor() else maxf(-41.,actor.velocity.y-.37)
			actor.velocity=vel
			actor.move_and_slide()
			if i%18==17:
				if last.distance_to(actor.position)<.016:break
				last=actor.position
		var ok:=actor.position.distance_to(target)<.236
		check(ok,"%s [%s] expected %s got %s"%[label,idx,target,actor.position])
		if not ok:return

func _test_elevators()->void:
	for door:Dictionary in district._lifts:
		for choice:int in [-1,0,1]:
			var pos:Vector3=door.pos+Vector3(choice*door.width*.317,0.,-1.31)
			_ground(pos,"lift door")
			check(district.hint(pos)!="","missing lift hint "+str(pos))
			var answer:String=district.interact(pos)
			var goal:Vector3=district.teleport
			check(answer!="" and goal.is_finite() and absf(pos.y-goal.y)>4.,"lift destination "+str(pos))
			_ground(goal,"lift arrival")
			district.teleport=Vector3.INF

func _test_stalls()->void:
	for spot:Vector3 in district.merchants:_ground(spot,"vendor")
	for stall:Dictionary in district.market.actions:
		var p:Vector3=stall.pos
		_ground(p,"stall")
		check(district.hint(p)==stall.hint and district.interact(p)!="","stall "+str(p))

func _test_steps()->void:
	var route:Array=[Vector3(24.94,7.,1.36)]
	for i:int in 10:
		var y:=7.+i*4.6
		var z:=4.+i*4.65
		route.append(Vector3(24.94,y,z+1.25))
		route.append(Vector3(36.41,y+4.6,z+1.25))
		route.append(Vector3(36.41,y+4.6,z+3.58))
		route.append(Vector3(24.94,y+4.6,z+3.58))
	route.append(Vector3(24.94,53.,54.34))
	route.append(Vector3(24.94,53.,62.19))
	_walk(route[0],route.slice(1),"ascent")
	route.reverse()
	_walk(route[0],route.slice(1),"descent")
	_walk(Vector3(36.21,20.8,15.68),[Vector3(56.84,20.8,15.68),Vector3(56.84,20.8,8.2),Vector3(64.,20.8,8.2)],"waterfall bridge")
	_walk(Vector3(54.537,20.8,7.247),[Vector3(54.537,20.8,15.68),Vector3(36.,20.8,15.68)],"scenic spur")
	_walk(Vector3(45.3,53.,31.83),[Vector3(45.3,53.,61.63)],"upper plaza")
	_walk(Vector3(-116.6,7.,1.9),[Vector3(116.6,7.,1.9)],"quay")
	for i:int in 10:
		var y:=7.+i*4.6
		var z:=4.+i*4.65+1.25
		var d:float=district.LEDGES[6][i]+2.81
		_walk(Vector3(14.,y,d),[Vector3(22.28,y,d),Vector3(22.28,y,z),Vector3(25.,y,z)],"west access to floor %d"%[i+1])
		_walk(Vector3(25.,y,z),[Vector3(22.28,y,z),Vector3(22.28,y,d),Vector3(14.,y,d)],"west return from floor %d"%[i+1])

func _test_terraces()->void:
	for k:int in 10:
		var y:=7.+4.6*k
		for span:Array in [[0,6],[7,9]]:
			var points:=[]
			var zprev:=0.
			for i:int in range(span[0],span[1]+1):
				var z:float=district.LEDGES[i][k]+2.74
				var x0:float=district.SPANS[i][0]
				var x1:float=district.SPANS[i][1]
				if i!=span[0] and z>zprev:
					points.append(Vector3(x0-.80,y,z))
				if i!=span[0] and z<zprev:
					points.append(Vector3(x0+.80,y,zprev))
				points.append(Vector3(x0+.80,y,z))
				points.append(Vector3(x1-.80,y,z))
				zprev=z
			_walk(points[0],points.slice(1),"gallery %d level %d"%[span[0],k+1])

func _run()->void:
	var timer:=Time.get_ticks_msec()
	district=load("res://scripts/hongya.gd").new()
	root.add_child(district)
	district.build(null)
	district.update_time(19.,.86)
	district.update_time(11.,0.)
	var b=district.b
	for mat:ShaderMaterial in b.surfaces+b.lettering:
		check(not mat.shader.get_shader_uniform_list().is_empty(),"shader "+str(mat.shader.resource_path))
	print("Hongya assembly ",Time.get_ticks_msec()-timer," ms. ",b.total," inst ",b.bodies," solids ",district.get_child_count()," children ",b.text_list.size()," signs")
	var budget:Dictionary={}
	for child in district.get_children():
		if child is MultiMeshInstance3D:
			var lod:int=roundi(child.visibility_range_end)
			if not budget.has(lod):budget[lod]=[0,0,0]
			budget[lod][0]+=1
			budget[lod][1]+=child.multimesh.instance_count
			var mesh:Mesh=child.multimesh.mesh
			budget[lod][2]+=mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()/3*child.multimesh.instance_count
	print("MultiMesh by range [draws, instances, max triangles] ",budget)
	await process_frame
	await physics_frame
	space=district.get_world_3d().direct_space_state
	for spot:Dictionary in district.stops():
		_ground(spot.pos,spot.name)
	_test_elevators()
	_test_stalls()
	var collider:=CollisionShape3D.new()
	var cap:=CapsuleShape3D.new()
	cap.radius=.34
	cap.height=1.78
	collider.shape=cap
	collider.position.y=.89
	actor.add_child(collider)
	actor.floor_snap_length=.53
	actor.floor_max_angle=deg_to_rad(55.)
	actor.floor_constant_speed=true
	actor.safe_margin=.005
	actor.max_slides=7
	root.add_child(actor)
	await physics_frame
	_test_steps()
	_test_terraces()
	print("Hongya checks ",tests," failed ",failures)
	actor.queue_free()
	district.queue_free()
	await process_frame
	quit(1 if failures>0 else 0)
