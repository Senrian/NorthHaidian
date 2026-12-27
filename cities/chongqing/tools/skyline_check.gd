extends SceneTree
## Isolated check. Run the Godot console binary with --headless --path game
## --script <absolute path to this file>. No project import or renderer needed.

const District = preload("res://scripts/skyline_district.gd")
const Skyline = preload("res://scripts/skyline.gd")
var failures:=0
var module
var actor:=CharacterBody3D.new()
var ground:=StaticBody3D.new()

class TreeSink extends Node:
	var count:=0
	func tree(_where:Vector3,_h:float,_kind:int)->void:
		count+=1

func _initialize()->void:
	call_deferred("_run")

func _check(ok:bool,what:String)->void:
	if ok:return
	failures+=1
	printerr("[Skyline] ",what)

func _platform(x0:float,x1:float,z0:float,z1:float,y:float)->void:
	var b:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(x1-x0,.5,z1-z0)
	b.position=Vector3((x0+x1)*.5,y-.25,(z0+z1)*.5)
	b.shape=box
	ground.add_child(b)

func _player()->void:
	var shape:=CapsuleShape3D.new()
	shape.radius=.34
	shape.height=1.78
	var col:=CollisionShape3D.new()
	col.position=Vector3.UP*.89
	col.shape=shape
	actor.add_child(col)
	actor.floor_snap_length=.53
	actor.floor_max_angle=deg_to_rad(55.)
	actor.floor_constant_speed=true
	actor.safe_margin=.005
	actor.max_slides=7
	root.add_child(actor)

func _advance(dir:Vector3,frame_count:int)->void:
	for _step in frame_count:
		actor.velocity.x=dir.x
		actor.velocity.z=dir.z
		actor.velocity.y=-.3 if actor.is_on_floor() else maxf(-41.,actor.velocity.y-22./60.)
		actor.move_and_slide()

func _walk(name:String,a:Vector3,b:Vector3,expected:bool=true)->void:
	actor.position=a+Vector3.UP*.086
	actor.velocity=Vector3.ZERO
	_advance(Vector3.ZERO,16)
	var delta:=b-a
	delta.y=0.
	var steps:=ceili(delta.length()*9.)
	var speed:=delta*60./maxf(steps,1.)
	_advance(speed,steps)
	_advance(Vector3.ZERO,15)
	var error:=actor.position.distance_to(b)
	_check((error<1.7)==expected and actor.is_on_floor(),name+" landed "+str(actor.position)+" wanted "+str(b)+" drift "+str(snappedf(error,.001)))

func _stats()->void:
	var materials:=0
	var objects:=0
	var triangles:=0
	var by_tier:={}
	var cost:={}
	var index:={}
	for n in module.get_children():
		var mesh:Mesh
		var copies:=1
		if n is MeshInstance3D:mesh=n.mesh
		elif n is MultiMeshInstance3D:
			mesh=n.multimesh.mesh
			copies=n.multimesh.instance_count
		else:continue
		objects+=copies
		materials+=1
		var face_count:=0
		for j in mesh.get_surface_count():
			var arrays:=mesh.surface_get_arrays(j)
			face_count+=maxi(0,arrays[Mesh.ARRAY_INDEX].size()/3)*copies
		triangles+=face_count
		var key:=str(n.name).get_slice("_",0)
		cost[key]=cost.get(key,0)+face_count
		var bin_id:=str(n.name).get_slice("_",1)
		index[bin_id]=index.get(bin_id,0)+face_count
		var tier:=int(n.visibility_range_end)
		by_tier[tier]=by_tier.get(tier,0)+face_count
	if "--bins" in OS.get_cmdline_user_args():print("[Skyline] costs ",cost," bins ",index)
	print("[Skyline] ",materials," draws before culling, ",objects," sheets / instances, ",triangles," triangles in all districts ",by_tier)

func _run()->void:
	var sink:=TreeSink.new()
	root.add_child(sink)
	module=Skyline.new()
	root.add_child(module)
	root.add_child(ground)
	_platform(-1480.,544.,90.,465.,53.)
	_platform(-1480.,544.,465.,575.,7.)
	_platform(620.,882.,96.,364.,16.)
	_platform(-870.,820.,-1000.,-490.,23.)
	_player()
	for mat in ["surface","print","square","facade","shop","glass","steps","lattice"]:
		var sh:Shader=load("res://shaders/skyline_"+mat+".gdshader")
		_check(sh and sh.get_shader_uniform_list().size()>0,mat+" shader")
	var start:=Time.get_ticks_msec()
	module.build(sink)
	module.update_time(10.55,0.)
	module.update_time(21.,1.)
	print("[Skyline] ",Time.get_ticks_msec()-start," ms, ",module.city._test_count+module.oldtown._test_count," shapes, ",module.get_child_count()," nodes, requested ",sink.count," trees")
	_stats()
	# The main headless path skips particles. Set up one standalone tray here
	# so changes to the GPU particle properties are still type-checked.
	var steam_owner:=Node3D.new()
	root.add_child(steam_owner)
	var machine=District.new()
	machine.host=steam_owner
	machine._is_headless=false
	machine._coffee_cup()
	_check(machine._spout!=null,"steam mesh")
	steam_owner.free()
	await physics_frame
	await physics_frame
	for stop in module.stops():
		_check(module.clear(stop.pos),"occupied arrival "+stop.name)
		_walk(stop.name,stop.pos,stop.pos)
	for pair:Array in [
		[District.GROUND_EXIT,District.LIFT_EXIT],
		[District.LIFT_EXIT,District.GROUND_EXIT]]:
		var point:Vector3=pair[0]
		_check(not module.hint(point).is_empty(),"lift prompt "+str(point))
		module.interact(point)
		_check(module.teleport==pair[1],"lift exit "+str(point))
		_walk("lift exit",module.teleport,module.teleport)
		module.teleport=Vector3.INF
	_walk("river to monument",Vector3(0,53,91),Vector3(0,53,273))
	_walk("paving west",Vector3(-1475,53,285),Vector3(-12,53,285))
	_walk("Shibati avenue",Vector3(-734,53,285),Vector3(-734,53,468))
	_walk("paving east",Vector3(537,53,285),Vector3(12,53,285))
	_walk("ropeway approach",Vector3(360,53,94),Vector3(360,53,464))
	_walk("bridge approach",Vector3(190,53,94),Vector3(190,53,459))
	_walk("bridge north",Vector3(190,23,-493),Vector3(190,23,-994))
	_walk("gallery east",Vector3(621,16,222),Vector3(881,16,222))
	_walk("opera on foot",Vector3(318.5,23,-493),Vector3(318.5,23,-691))
	_walk("opera west stairs",Vector3(210.2,23,-599),Vector3(231,26,-599))
	_walk("monument boundary",Vector3(0,53,265),Vector3(0,53,285),false)
	_walk("west gallery window",District.LIFT_EXIT,Vector3(724.4,262,221.7))
	_walk("gallery barrier",District.LIFT_EXIT,Vector3(715.,262,221.7),false)
	_walk("north atrium",Vector3(739,262,216),Vector3(739,262,166))
	_walk("south atrium",District.LIFT_EXIT,Vector3(738,262,288))
	_walk("bookshop entrance",Vector3(7.,53.,341.),Vector3(22.78,53.,341.))
	_walk("reading table",Vector3(22.78,53.,336.),Vector3(22.78,53.,346.36))
	for i in 4:
		var at:=Vector3(22.978,53.,District.BOOK_Z[i])
		_check(not module.hint(at).is_empty(),"book prompt "+str(i))
		_check(str(module.interact(at)).contains(District.BOOK_TITLES[i]),"book "+str(i))
	_check(module.book_mask==15,"four bookmarks")
	_walk("bookshop stairwell",Vector3(19.642,53.,341.),Vector3(19.642,53.,349.82))
	_walk("bookshop up",Vector3(19.642,53.,349.82),Vector3(31.68,58.16,349.82))
	_walk("bookshop landing",Vector3(31.69,58.16,349.82),Vector3(31.69,58.16,345.26))
	_walk("cafe floor",Vector3(31.69,58.16,346.287),Vector3(26.84,58.16,346.287))
	_walk("cafe coffee",Vector3(26.84,58.16,346.287),Vector3(26.84,58.16,336.59))
	_walk("cafe terrace",Vector3(26.84,58.16,339.308),Vector3(13.21,58.16,339.308))
	_walk("cafe rail",District.COFFEE_VIEW,Vector3(13.31,58.16,326.),false)
	_walk("bookshop down",Vector3(31.86,58.16,349.82),Vector3(19.642,53.,349.82))
	module.interact(District.COUNTER)
	_check(module.city.tray.visible,"cup missing")
	module.interact(District.COUNTER)
	_check(not module.city.tray.visible,"cup not cleared")
	module.free()
	actor.free()
	ground.free()
	sink.free()
	print("[Skyline] ",failures," failures")
	quit(0 if failures==0 else 1)
