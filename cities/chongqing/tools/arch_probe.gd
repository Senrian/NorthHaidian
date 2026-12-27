extends SceneTree
## Run from the source folder after asset import.
## godot --headless --path game -s "$(Resolve-Path tools/arch_probe.gd)"

const Bridge=preload("res://scripts/arch.gd")
var weather:=2
var trees:=0
var meshes:=0
var triangles:=0
var colliders:=0
var b:Bridge
var capsule:=CapsuleShape3D.new()
var errors:=0
var samples:=0
func tree(_pos:Vector3,_h:float,_kind:int=0)->void:trees+=1
func _initialize():_verify.call_deferred()
func _verify():
	b=Bridge.new()
	root.add_child(b)
	var start:=Time.get_ticks_msec()
	b.build(self)
	print("Bridge built ",Time.get_ticks_msec()-start," ms")
	b.update_time(13.0,0.1)
	b.update_time(21.0,1.0)
	print("Shader uniforms ",b.surface.shader.get_shader_uniform_list().size())
	_tally(b)
	print("BRIDGE TOTAL ",meshes," meshes ",triangles," triangles ",colliders," shapes ",trees," trees")
	if triangles>120000:
		push_error("Eastern bridge geometry exceeded 120,000 triangles")
		errors+=1
	var roads:=Bridge.Kit.new([])
	roads.wall(1669.0,6.0,-420,382.0,2.0,80.0)
	roads.wall(1694.0,6.0,1057.5,432.0,2.0,115.0)
	b.add_child(roads.body)
	capsule.radius=0.34
	capsule.height=1.8
	await physics_frame
	await physics_frame
	for site in b.stops():
		_check(site.pos)
		print(site.name," ",site.pos)
	for s:float in [-1.0,1.0]:
		var x:=Bridge.AXIS+s*Bridge.PATH
		for j in 2:
			var p:=Vector3(x,7.082,Bridge.TOWERS[j]+(8.361 if j==0 else -8.361))
			_check(p)
			if b.hint(p).is_empty():errors+=1
			var op:=b.interact(p)
			if op.is_empty() or not b.teleport_look().is_finite():errors+=1
			var high:=b.teleport
			if b.hint(high).is_empty() or absf(high.y-58.0)>0.19:errors+=1
			_check(high)
			op=b.interact(high)
			if op.is_empty() or b.teleport.distance_to(p)>=0.214:errors+=1
		for i in 3476:
			for offset:float in [-1.16,0.0,1.16]:
				var p:=Vector3(x+offset,58.08,lerpf(-407.95,1016.42,i/3475.0))
				_check(p)
		_step(Vector3(x,58.068,-404.54),Vector3(x,58.001,1012.78))
		_step(Vector3(x,58.068,1012.78),Vector3(x,58.001,-404.54))
	_step(Vector3(1495.0,7.093,-404.54),Vector3(1600.0,7.011,-404.54))
	_step(Vector3(1495.0,7.093,1012.78),Vector3(1600.0,7.011,1012.78))
	for z:float in [-399.0,1020.0]:
		var end:=Vector3(1920.627,7.033,z)
		var start_at:=Vector3(1600.0,7.083,z)
		_step(start_at,end)
		_step(end,start_at)
		for i in 845:_check(start_at.lerp(end,i/844.0))
	for i in 780:
		b._process(0.177)
		for train:Node3D in b._trains:
			if not train.position.is_finite():errors+=1
	print("BRIDGE TEST ",samples," sampled positions, ",errors," problems")
	quit(1 if errors>0 else 0)
func _check(p:Vector3):
	samples+=1
	if not p.is_finite():
		errors+=1
		return
	var space:=b.get_world_3d().direct_space_state
	var f:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*0.37,p-Vector3.UP*0.36))
	if f.is_empty() or absf(f.position.y-p.y)>0.18:
		if errors<8:print("Floor ",p)
		errors+=1
		return
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=capsule
	query.transform.origin=p+Vector3.UP*0.94
	if not space.intersect_shape(query).is_empty():
		if errors<8:print("Blocked ",p)
		errors+=1
func _tally(n:Node):
	if n is CollisionShape3D:colliders+=1
	if n is MeshInstance3D:
		var m:=n.mesh as ArrayMesh
		meshes+=1
		var count:=0
		for i in m.get_surface_count():count+=int(m.surface_get_array_index_len(i)/3)
		triangles+=count
		print(n.name," : ",count)
	for child in n.get_children():_tally(child)

func _step(a:Vector3,target:Vector3)->void:
	var actor:=CharacterBody3D.new()
	actor.floor_constant_speed=true
	actor.floor_snap_length=0.53
	actor.floor_max_angle=deg_to_rad(55)
	actor.safe_margin=0.005
	actor.max_slides=7
	var shape:=CollisionShape3D.new()
	shape.shape=capsule
	shape.position.y=0.90
	actor.add_child(shape)
	actor.position=a
	b.add_child(actor)
	var dt:=1.0/Engine.physics_ticks_per_second
	var limit:=ceili((a.distance_to(target)+1.4)/(5.14*dt))
	for i in limit:
		var heading:=target-actor.position
		heading.y=0
		if heading.length()<0.15:break
		var v:=heading.normalized()*5.14
		v.y=-0.3 if actor.is_on_floor() else maxf(-41.0,actor.velocity.y-22.0*dt)
		actor.velocity=v
		actor.move_and_slide()
	print("Body travelled ",actor.position.distance_to(a)," to ",actor.position)
	if actor.position.distance_to(target)>0.286:errors+=1
	actor.free()
