extends SceneTree
const Longmen=preload("res://scripts/longmen.gd")
const Walk=preload("res://scripts/longmen_walk.gd")
const Places=preload("res://scripts/longmen_places.gd")
const Kit=preload("res://scripts/transit_mesh.gd")
var world:Longmen
var trees:=0
var meshes:=0
var triangles:=0
var bodies:=0
var issues:=0
var rays:=0
var capsule:=CapsuleShape3D.new()

func tree(_pos:Vector3,_h:float,_kind:int=0)->void:
	trees+=1

func _initialize():
	_test.call_deferred()

func _test():
	world=Longmen.new()
	root.add_child(world)
	var now:=Time.get_ticks_msec()
	world.build(self)
	print("BUILD ",Time.get_ticks_msec()-now," ms")
	world.update_time(11.5,0.01)
	world.update_time(18.6,0.83)
	_tally(world)
	print(meshes," meshes, ",triangles," triangles, ",bodies," shape proxies, ",trees," trees")
	# Recreate the two public paving levels owned by district.gd.
	var g:=Kit.new([])
	g.wall(134.0,6.0,1057.5,468,2.0,115.0)
	g.wall(134.0,41.0,1142.5,468,2.0,55.0)
	world.add_child(g.body)
	capsule.radius=0.34
	capsule.height=1.8
	await physics_frame
	await physics_frame
	for item in world.stops():
		var pos:Vector3=item.pos
		print(item.name," ",pos," ",world.hint(pos))
		_test_point(pos)
	for i in 3:
		var route:=Walk.path(i)
		var n:=issues
		for j in range(route.size()-1):
			_segment(route[j],route[j+1])
		_traverse(route,2.72)
		route.reverse()
		_traverse(route,5.14)
		print("stair ",i,": ",issues-n," problems on ascent and return")
	for i in 6:
		var n:=issues
		# The public through route passes in front of the stone gateway
		# on the lower pavement and inside the rail on each upper lane.
		var z:=1064.0+10.2*i+([0.229,2.192,2.192,2.192,2.192,1.242][i] as float)
		var h:=7.0+7*i
		_segment(Vector3(-46.5,h,z),Vector3(307.1,h,z))
		print("lane ",i,": ",issues-n," obstructions")
	for i in 3:
		var p:Vector3=Longmen.STAMPS[i]+Vector3(0,0,-1.315)
		_test_point(p)
		print(world.interact(p))
	_check(world.stamp_count()==3 and world.stamp_mask==7,"incomplete stamp collection")
	world.stamp_mask=13
	_check(world.stamp_count()==2 and world.stamp_mask==5,"stamp restore mask")
	for i in 3:_check(world.sights.impressions[i].visible==(i!=1),"stamp desk visibility")
	for record in world.sights.stands:
		var p:Vector3=record.at+Vector3(1.292,0,0.836)
		_test_point(p)
		print(world.interact(p))
		_check(world.riding,"failed to sit")
		if world.riding:
			_check(world.ride_view().is_finite(),"seat view invalid")
			_check(world.leave().distance_to(p)<0.15,"wrong return point")
	print(world.interact(Places.DRUM-Vector3.BACK*2.14))
	print("LONGMEN PROBE ",rays," sampled positions, ",issues," issues")
	quit(0 if issues==0 else 1)

func _traverse(route:Array[Vector3],speed:float)->void:
	var player:=CharacterBody3D.new()
	player.floor_snap_length=0.53
	player.floor_max_angle=deg_to_rad(55.0)
	player.floor_constant_speed=true
	player.safe_margin=0.005
	player.max_slides=7
	var shape:=CollisionShape3D.new()
	shape.shape=capsule
	shape.position.y=capsule.height*0.5
	player.add_child(shape)
	player.position=route[0]+Vector3.UP*0.081
	world.add_child(player)
	var dt:=1.0/Engine.physics_ticks_per_second
	var acc:=dt*maxf(19.0,speed*6.0)
	for step in range(1,route.size()):
		var target:=route[step]
		var max_steps:=ceili((player.position.distance_to(target)+2.0)/(speed*dt))
		for i in max_steps:
			var dir:=target-player.position
			dir.y=0
			if dir.length()<0.148:break
			dir=dir.normalized()
			var v:=player.velocity
			v.x=move_toward(v.x,dir.x*speed,acc)
			v.z=move_toward(v.z,dir.z*speed,acc)
			if not player.is_on_floor():v.y=maxf(-41.0,v.y-dt*22.0)
			elif v.y<=0.0:v.y=-0.3
			player.velocity=v
			player.move_and_slide()
		if player.position.distance_to(target)>0.322:
			_check(false,"body blocked on step "+str(step)+" at "+str(player.position)+" heading for "+str(target))
			break
	player.free()

func _segment(a:Vector3,b:Vector3)->void:
	var n:=maxi(1,ceili(a.distance_to(b)/0.216))
	for i in n+1:_test_point(a.lerp(b,float(i)/n))

func _test_point(expected:Vector3)->void:
	rays+=1
	var space:=world.get_world_3d().direct_space_state
	var y:=Vector3.UP
	var result:=space.intersect_ray(PhysicsRayQueryParameters3D.create(expected+y*0.531,expected-y*0.554))
	if result.is_empty() or absf(result.position.y-expected.y)>0.189:
		_check(false,"floor missing at "+str(expected))
		return
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=capsule
	query.transform.origin=result.position+y*0.998
	var hits:=space.intersect_shape(query,1)
	if not hits.is_empty():
		var body:StaticBody3D=hits[0].collider
		var shape:=body.get_child(hits[0].shape)
		_check(false,"obstruction at "+str(expected)+" against "+str(shape.position)+" of "+str(body.get_parent().name))

func _check(condition:bool,error:String)->void:
	if not condition:
		if issues<75:print(error)
		issues+=1

func _tally(n:Node)->void:
	if n is CollisionShape3D:bodies+=1
	if n is MeshInstance3D:
		meshes+=1
		var m:=n.mesh as ArrayMesh
		for i in m.get_surface_count():triangles+=int(m.surface_get_array_index_len(i)/3.0)
	for child in n.get_children():_tally(child)
