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

func _through(start:Vector3,targets:Array,label:String)->void:
	_walk(start,targets,label)
	var path:=targets.duplicate()
	path.push_front(start)
	path.reverse()
	_walk(path[0],path.slice(1),label+" inbound")

func _test_stops()->void:
	for p:Vector3 in district.site.seats:
		var spot:=p+Vector3.BACK*1.019
		_ground(spot,"seat")
		check(district.hint(spot)!="","seat hint "+str(spot))
		check(district.interact(spot)!="" and district.riding,"enter seat")
		var pose:Transform3D=district.ride_view()
		check(pose.origin.distance_to(p)<1.4,"camera chair")
		var v:Vector3=district.Site.STAGE-pose.origin
		check(pose.basis.z.dot(v.normalized())<-.96,"facing stage")
		district.swap()
		check(district.ride_view().origin.distance_to(district.Site.STAGE)<5.8,"closeup")
		var back:Vector3=district.leave()
		check(not district.riding and back.distance_to(spot)<.07,"leave seat")
	for sign:Dictionary in district.site.markers:
		_ground(sign.pt,sign.title)
		check(district.hint(sign.pt)!="" and district.interact(sign.pt)==sign.body,"marker "+sign.title)
	for i:int in 280:district.opera._place(i*.091)

func _test_walks()->void:
	_through(Vector3(395.,7.,536.7),[Vector3(502.,7.,536.7)],"old street")
	_through(Vector3(450.,7.,536.7),[Vector3(450.,7.,509.)],"alley for pedestrians")
	_through(Vector3(477.,7.,536.7),[Vector3(477.,7.,506.),Vector3(477.,9.05,496.8),Vector3(477.,9.05,484.9)],"palace")
	_through(Vector3(477.,7.,510.),[Vector3(450.,7.,510.),Vector3(444.3,9.35,510.),Vector3(434.5,9.35,510.),Vector3(434.5,9.35,494.192)],"qian")
	_through(Vector3(434.5,9.35,501.),[Vector3(427.6,9.35,501.),Vector3(421.,11.4,501.),Vector3(410.,11.4,501.)],"qian to guangdong")
	_through(Vector3(407.5,7.,536.7),[Vector3(407.5,7.,523.757),Vector3(407.5,11.4,510.163),Vector3(407.5,11.4,495.),Vector3(416.683,11.4,495.),Vector3(416.683,12.743,484.452),Vector3(408.,12.743,484.452)],"guangdong stage")
	_through(Vector3(434.5,9.35,494.192),[Vector3(436.6,9.35,494.18),Vector3(436.6,9.35,489.877),Vector3(442.356,9.35,489.877),Vector3(442.356,10.72,484.662),Vector3(434.5,10.72,484.662)],"qian stage")

func _run()->void:
	var timer:=Time.get_ticks_msec()
	district=load("res://scripts/huiguan.gd").new()
	root.add_child(district)
	district.build(null)
	district.update_time(19.,.86)
	district.update_time(11.,0.)
	var b=district.b
	b.body(Vector3(450.,6.,505.),Vector3(124.,2.,85.))
	for mat:ShaderMaterial in b.surfaces+b.lettering:
		check(not mat.shader.get_shader_uniform_list().is_empty(),"shader "+str(mat.shader.resource_path))
	print("Huiguan assembly ",Time.get_ticks_msec()-timer," ms. ",b.total," inst ",b.bodies," solids ",district.get_child_count()," children ",b.text_list.size()," signs")
	var ts:=TextServerManager.get_primary_interface()
	for board in b.text_list:
		var rid:RID=b.face(board.serif).get_rids()[0]
		var complete:=true
		for ch:String in board.text:
			if ch=="\n":continue
			var glyph:=ts.font_get_glyph_index(rid,96,ch.unicode_at(0),0)
			if glyph<=0 or ts.font_get_glyph_texture_idx(rid,Vector2i(96,0),glyph)<0:complete=false
		check(complete,"missing font "+board.text)
	print("Batched surface triangles ",b.sheet_tri)
	var sample_time:=Time.get_ticks_msec()
	for kind:int in 4:
		var snd:AudioStreamWAV=district.music.voice(kind)
		var wave:=snd.data
		var peak:=0
		for i:int in range(0,wave.size(),12):peak=maxi(peak,absi(wave.decode_s16(i)))
		check(peak<32767 and peak>3890 and snd.get_length()>.2,"audio "+str(kind))
	print("Audio check ",Time.get_ticks_msec()-sample_time," ms")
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
	_test_stops()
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
	_test_walks()
	print("Huiguan checks ",tests," failed ",failures)
	actor.queue_free()
	district.queue_free()
	await process_frame
	quit(1 if failures>0 else 0)
