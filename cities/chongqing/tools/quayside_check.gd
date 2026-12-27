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


class TestCity:
	func tree(_p:Vector3,_h:float,_kind:int):
		pass

func _run():
	var timer:=Time.get_ticks_msec()
	district=load("res://scripts/district.gd").new()
	root.add_child(district)
	var city:=TestCity.new()
	district.w=city
	district.ground=Node3D.new()
	district.add_child(district.ground)
	district.flooring=load("res://scripts/craft.gd").new(district.ground)
	district.rng.seed=630522
	district.land(-2080.,544.,63.,77.,53.)
	district._terraces()
	district.flooring.finish()
	district.q.finish()
	var home=district._quay
	var b=home.b
	for mat:ShaderMaterial in b.surfaces+b.lettering:
		check(not mat.shader.get_shader_uniform_list().is_empty(),"shader "+str(mat.shader.resource_path))
	print("Quay assembly ",Time.get_ticks_msec()-timer," ms. ",b.total," inst ",b.bodies," solids ",b.holder.get_child_count()," children ",b.text_list.size()," signs")
	var panel:Array=b.shapes[b.PANE].surface_get_arrays(0)
	check(panel[Mesh.ARRAY_NORMAL][0].z>.999 and panel[Mesh.ARRAY_VERTEX][0].z>.499,"pane facing and offset")
	var glyphs:=0
	for material:ShaderMaterial in b.lettering:
		var page:Texture2D=material.get_shader_parameter("type_page")
		glyphs+=page.get_width()*page.get_height()
	print("Sign pages ",b.lettering.size()," atlas pixels ",glyphs)
	var budget:Dictionary={}
	var by_shape:Dictionary={}
	for child in home.get_children():
		if child is MultiMeshInstance3D:
			var lod:int=roundi(child.visibility_range_end)
			if not budget.has(lod):budget[lod]=[0,0,0]
			budget[lod][0]+=1
			budget[lod][1]+=child.multimesh.instance_count
			var mesh:Mesh=child.multimesh.mesh
			var triangles:int=mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()/3*child.multimesh.instance_count
			budget[lod][2]+=triangles
			var kind:int=b.shapes.find(mesh)
			if mesh==b.pin:kind=50
			elif mesh==b.button:kind=51
			by_shape[kind]=by_shape.get(kind,0)+triangles
	print("Geometry triangles by shape ",by_shape)
	print("MultiMesh by range [draws, instances, max triangles] ",budget)
	await process_frame
	await physics_frame
	space=district.get_world_3d().direct_space_state
	for spot:Dictionary in district.stops():
		_ground(spot.pos-Vector3.UP*.09,spot.name)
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
	for x:float in [-1712.,-734.,-210.,369.]:
		for dx:float in [-3.08,-1.55,0.,1.55,3.08]:
			var lane:=x+dx
			var route:=[Vector3(lane,7.,3.66),Vector3(lane,19.8,22.61),Vector3(lane,36.4,44.61),Vector3(lane,53.,64.91)]
			_walk(route[0],route.slice(1),"ascending")
			route.reverse()
			_walk(route[0],route.slice(1),"descending")
			for aim:Vector3 in route:
				actor.position=Vector3.ZERO
				_ground(aim,"route")
		for window:Vector3 in [Vector3(x-3.53,19.8,22.733),Vector3(x+3.53,36.4,44.616)]:
			var middle:=Vector3(x,window.y,window.z)
			_walk(middle,[window,middle],"meal window")
		_walk(Vector3(x-13.,7.,1.78),[Vector3(x+13.,7.,1.78)],"street")
		_walk(Vector3(x-13.,53.,65.1),[Vector3(x+13.,53.,65.1)],"top")
	print("Quayside checks ",tests," failed ",failures)
	actor.queue_free()
	district.queue_free()
	await process_frame
	quit(1 if failures>0 else 0)
