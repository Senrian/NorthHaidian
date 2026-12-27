extends SceneTree
const Transit=preload("res://scripts/transit.gd")
var trees:=0
var world:Transit
var triangles:=0
var verts:=0
var meshes:=0
var colliders:=0
var failures:=0

func tree(_pos:Vector3,_h:float,_kind:int=0)->void:
	trees+=1

func _initialize():
	_test.call_deferred()

func _test():
	world=Transit.new()
	root.add_child(world)
	var start:=Time.get_ticks_msec()
	world.build(self)
	world.set_process(false)
	print("BUILD ",Time.get_ticks_msec()-start," ms")
	_stats(world)
	print("meshes ",meshes," total triangles ",triangles," vertices ",verts," colliders ",colliders," trees ",trees)
	var public_road:=Transit.Kit.new([])
	public_road.wall(-890.0,6.0,-18.0,1250.0,2.0,36.0)
	public_road.wall(-890.0,52.0,76.5,1250.0,2.0,27.0)
	world.add_child(public_road.body)
	await physics_frame
	await physics_frame
	for item in world.stops():
		_test_floor(item.pos)
	for j in 2:
		_walk_stairs(j)
		_walk_station(j)
		var pos:=Vector3(Transit.X[j],7.04,3.5)
		print("street ",pos," ",world.hint(pos))
		world.interact(pos)
		var at:=world.teleport
		assert(world.teleport_look().is_finite())
		assert(absf(world.teleport_look().z-Transit.Z[j])<absf(at.z-Transit.Z[j]))
		_test_floor(at)
		print("boarding ",at," ",world.hint(at))
		assert(world.hint(at).contains("登车"))
		world.interact(at)
		assert(world.riding)
		for i in 623:
			if not world.riding: break
			world._process(0.101)
			var v:=world.ride_view()
			assert(v.is_finite())
			if i%75==0:
				print("t ",i*0.101," cam ",v.origin," ",world.hint(at))
		assert(not world.riding)
		print("arrival ",world.arrival," ",world.hint(world.arrival))
		_test_floor(world.arrival)
		world.interact(world.arrival)
		assert(world.teleport.distance_to(world._landing(1-j,1-j))<0.2)
		_test_floor(world.teleport)
		world.interact(world.teleport)
		assert(world.riding)
		world._process(2.0)
		_test_floor(world.leave())
		assert(not world.riding)
		var upper:=Vector3(Transit.X[j],53.1,62.84)
		world.interact(upper)
		_test_floor(world.teleport)
		world.interact(world.teleport+Vector3(7.0,0,1.11 if j==0 else -1.11))
		assert(world.teleport.distance_to(upper)<0.25)
		_test_floor(upper)
		world.interact(upper)
		world.interact(world.teleport+Vector3(-7.0,0,1.11 if j==0 else -1.11))
		assert(world.teleport.y<10)
		_test_floor(world.teleport)
		world.update_time(13.0,0.5)
	print("TRANSIT PROBE OK" if failures==0 else "TRANSIT PROBE %d failures"%failures)
	quit(0 if failures==0 else 1)

func _walk_station(st:int)->void:
	var x:float=Transit.X[st]
	var z:float=Transit.Z[st]
	var n:=failures
	var entry:Array[Vector3]=[Vector3(x,7.08,-31.447),Vector3(x,7.08,z-11.059)]
	_follow(entry,2.72)
	for j in 2:
		var sign_dir:=1.0 if j==0 else -1.0
		var plane:=z+sign_dir*5.661
		var route:Array[Vector3]=[Vector3(x-30.0,27.076,plane),Vector3(x+30.0,27.076,plane)]
		_follow(route,5.14)
		var elevators:Array[Vector3]=[]
		for e in [-7.0,0.0,7.0]:
			var exit:=Vector3(x+e,27.077,z+sign_dir*6.953)
			assert(world.hint(exit)!="")
			elevators.append(exit)
		_follow(elevators,2.72)
	print("Public street and both platforms ",st," ",failures-n," failures")

func _walk_stairs(st:int)->void:
	var base:=-1241.0 if st==0 else -488.0
	var route:Array[Vector3]=[Vector3(base+47.877,7.062,-1.1)]
	for k in 3:
		var x:=base+(7.0 if k==1 else 46.0)
		var s:=1.0 if k==1 else -1.0
		var foot:=Vector3(x,7.0+46.0*k/3.0,31.43+k*5.75)
		var top:=foot+Vector3(39.0*s,46.0/3.0,0)
		route.append(foot-Vector3(1.857*s,0,0))
		route.append(foot)
		route.append(top)
		route.append(top+Vector3(1.857*s,0,0))
	route.append(Vector3(base+5.0,53.01,54.22))
	route.append(Vector3(base+5.0,53.01,65.468))
	route.append(Vector3(Transit.X[st],53.01,65.468))
	route.append(Vector3(Transit.X[st],53.01,62.79))
	var n:=failures
	_follow(route,2.72)
	route.reverse()
	_follow(route,5.14)
	print("Outdoor stair routes ",st," ascent and descent ",failures-n," failures")

func _follow(route:Array[Vector3],speed:float)->void:
	var body:=CharacterBody3D.new()
	body.floor_snap_length=0.53
	body.floor_constant_speed=true
	body.floor_max_angle=deg_to_rad(55.0)
	body.safe_margin=0.005
	body.max_slides=7
	var shape:=CollisionShape3D.new()
	var cap:=CapsuleShape3D.new()
	cap.height=1.8
	cap.radius=0.34
	shape.position.y=0.9
	shape.shape=cap
	body.add_child(shape)
	body.position=route[0]+Vector3.UP*0.091
	world.add_child(body)
	var dt:=1.0/Engine.physics_ticks_per_second
	var acc:=maxf(19.0,speed*6.0)*dt
	for i in range(1,route.size()):
		var goal:=route[i]
		var limit:=ceili((goal.distance_to(body.position)+2.3)/(dt*speed))
		for k in limit:
			var dir:=goal-body.position
			dir.y=0.0
			if dir.length()<0.154:break
			dir=dir.normalized()
			var v:=body.velocity
			v.x=move_toward(v.x,dir.x*speed,acc)
			v.z=move_toward(v.z,dir.z*speed,acc)
			v.y=-0.3 if body.is_on_floor() else maxf(-41.0,v.y-22.0*dt)
			body.velocity=v
			body.move_and_slide()
		if goal.distance_to(body.position)>0.347:
			failures+=1
			print("WALK BLOCKED ",body.position," -> ",goal)
			break
	body.free()

func _test_floor(p:Vector3):
	var space:=world.get_world_3d().direct_space_state
	var result:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.8,p-Vector3.UP*0.25))
	if result.is_empty() or absf(result.position.y-p.y)>0.20:
		print("MISSING FLOOR ",p)
		failures+=1
	else:
		print("  standing at ",p," floor ",result.position.y)
	var shape:=CapsuleShape3D.new()
	shape.radius=0.34
	shape.height=1.8
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=shape
	query.transform.origin=p+Vector3.UP*0.94
	if not space.intersect_shape(query).is_empty():
		print("OBSTRUCTION at ",p)
		failures+=1

func _stats(n:Node):
	if n is CollisionShape3D:colliders+=1
	if n is MeshInstance3D:
		meshes+=1
		var m:=n.mesh as ArrayMesh
		for i in m.get_surface_count():
			triangles+=int(m.surface_get_array_index_len(i)/3.0)
			verts+=m.surface_get_array_len(i)
	for child in n.get_children(): _stats(child)
