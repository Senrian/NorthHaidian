extends SceneTree
## Run from anywhere with Godot --headless --path game --script <absolute path>
## Uses the actual three piers, fishing controller and cruise paths, with simple
## shore patches in place of the rest of the city.
const District=preload("res://scripts/district.gd")
const Fishing=preload("res://scripts/fishing.gd")
const Cruise=preload("res://scripts/cruise.gd")
const Y:=Vector3.UP
const Z:=Vector3.BACK
const X:=Vector3.RIGHT
class Host:
	var testing:=true
	var silent:=true
	var cam:=Camera3D.new()
	var sounds
	var running:=false
	var paused:=false
	var hud
	var light:={"water":ShaderMaterial.new()}
	var fov:=66.
var host:=Host.new()
var fishing:=Fishing.new()
var vessel:=Cruise.new()
var district:District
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

func _route(start:Vector3,targets:Array,label:String)->void:
	_walk(start,targets,label)
	var path:=targets.duplicate()
	path.push_front(start)
	path.reverse()
	_walk(path[0],path.slice(1),label+" return")

func _walks()->void:
	for j:int in 3:
		var start:Vector3=District.DOCKS[j]
		var home:Vector3=District.POSTS[j]
		var out:=Z*(1. if j==1 else -1.)
		var spot:Vector3=fishing.stops()[2-j].pos-Y*.056
		var route:=[home-out*3.81,home]
		if j<2:
			route.append(home-X*17.83)
			route.append(home-X*21.79)
			route.append(Vector3(spot.x,home.y,home.z))
		route.append(spot)
		_route(start-out*2.178,route,"from bank to "+str(j))
		if j==2:continue
		_route(home,[home+out*2.36],"boarding "+str(j))
		for k:float in [-1.,1.]:
			var e:=home+Z*k*.963
			_route(e,[Vector3(spot.x+2.,home.y,e.z)],"clear walk on "+str(j)+" lane "+str(k))

func _clear(a:Vector3,end:Vector3,label:String)->void:
	var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(a,end))
	check(hit.is_empty(),label+" at "+str(hit.get("position",Vector3.INF)))

func _stress(i:int)->void:
	var p:Vector3=Fishing.FEET[i]
	var sight:=0
	var hits:=0
	var fight_frames:=0
	for side:float in [-.79,.79]:
		for roll:float in [-.65,.94]:
			fishing.interact(p)
			fishing.set_process(false)
			fishing.cast()
			fishing._trigger(1,false)
			fishing._state(Fishing.WAIT)
			fishing.cast_range=Fishing.REACH[i]+roll
			fishing.distance_left=fishing.cast_range
			fishing.rig.lateral=side
			fishing._show_scene(1./60.)
			for j:int in 16:fishing._step(1./60.)
			fishing._state(Fishing.BITE)
			fishing._trigger(2,true)
			for j:int in 780:
				if fishing.tension>.717:fishing._trigger(2,false)
				elif fishing.tension<.256:fishing._trigger(2,true)
				fishing._step(1./60.)
				if fishing.state!=Fishing.FIGHT:break
				fight_frames+=1
				var fish:Vector3=fishing.rig.catch_node.global_position
				var tip:=fishing.rig.rods[-1].global_position
				var eye:Vector3=Fishing.EYES[i]
				if not space.intersect_ray(PhysicsRayQueryParameters3D.create(tip,fish)).is_empty():hits+=1
				if not space.intersect_ray(PhysicsRayQueryParameters3D.create(eye,fish)).is_empty():sight+=1
			check(fishing.state==Fishing.LANDED,"extreme cast "+str(i))
			fishing.leave()
	check(fight_frames>0 and hits==0 and sight==0,"extreme test "+str(i)+" hits "+str(hits)+" blocked "+str(sight))
	print("Seat ",i," extreme-cast fight frames ",fight_frames," line hits ",hits," view blocked ",sight)

func _cast(i:int)->void:
	var spot:Dictionary=fishing.stops()[i]
	var view:Vector3=Fishing.EYES[i]
	var dir:Vector3=Fishing.DIRECTIONS[i]
	var side:=dir.cross(Y)
	var p:Vector3=spot.pos-Y*.056
	_ground(p,spot.name)
	_ground(Fishing.FEET[i],spot.name+" standing")
	check(fishing.hint(p)!="" and fishing._at(p)==i,"wrong seat")
	check(vessel.hint(p)=="","boarding overlaps seat")
	_clear(view,view+dir*67.5,"sight line "+str(i))
	for k:float in [-1.,0.,1.]:
		for reach:float in [1.91,3.8,6.3,Fishing.REACH[i]+3.04]:
			var goal:=view+dir*reach-Y*(view.y-.06)+side*k*minf(2.39,reach*.625)
			_clear(view,goal,"angler to float "+str(i))
			_clear(goal+Y*2.46,goal-Y*.21,"surface "+str(i))
	for k:float in [-1.,1.]:
		_clear(view,view+dir*6.+side*4.29*k-Y*1.64,"field of view "+str(i))
	fishing.interact(p)
	fishing.set_process(false)
	check(fishing.riding and fishing.active and fishing.site==i,"cannot fish "+str(i))
	check(fishing.ride_view().origin.distance_to(view)<.001,"seated camera "+str(i))
	check(not fishing.rig.rack_nodes[i].visible,"rack still visible")
	fishing._rng.seed=8739+i*123
	fishing.cast()
	fishing._trigger(1,false)
	var collisions:=0
	var boom:=0
	for j:int in 499:
		fishing._step(1./60.)
		if fishing.state==fishing.BITE:break
		if j%5:continue
		var tip:=fishing.rig.rods[-1].global_position
		var bob:=fishing.rig.bob.global_position
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(tip,bob)).is_empty():collisions+=1
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(view,bob)).is_empty():boom+=1
	check(fishing.state==fishing.BITE,"bite "+str(i))
	fishing._trigger(2,true)
	for j:int in 740:
		if fishing.tension>.66:fishing._trigger(2,false)
		elif fishing.tension<.3:fishing._trigger(2,true)
		fishing._step(1./60.)
		if fishing.state!=fishing.FIGHT:break
		if j%3:continue
		var end:Vector3=fishing.rig.catch_node.global_position
		var tip:=fishing.rig.rods[-1].global_position
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(tip,end)).is_empty():collisions+=1
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(view,end)).is_empty():boom+=1
	check(collisions==0 and boom==0,"fouled line "+str(i)+" "+str(collisions)+" sight blocked "+str(boom))
	check(fishing.state==fishing.LANDED and fishing.tally==1,"caught "+str(i))
	for j:int in 42:fishing._step(1./60.)
	fishing._trigger(2,false)
	fishing.cast()
	fishing._trigger(1,false)
	for j:int in 96:fishing._step(1./60.)
	check(fishing.state==fishing.READY,"release")
	check(fishing.leave().distance_to(Fishing.FEET[i])<.01,"exit point")
	print("Seat ",spot.name," ",view," ",fishing.fish[0]," ",fishing.length_cm," cm. Line hits ",collisions," visual hits ",boom)

func _boat_size()->Vector3:
	var bounds:=AABB()
	for n in vessel.boat.get_children():
		if n is MultiMeshInstance3D:
			var mesh:MultiMesh=n.multimesh
			var box:=mesh.mesh.get_aabb()
			for j:int in mesh.instance_count:
				bounds=bounds.merge(mesh.get_instance_transform(j)*box)
		elif n is MeshInstance3D:
			bounds=bounds.merge(n.mesh.get_aabb())
	var size:=bounds.position.abs().max(bounds.end.abs())
	check(size.x>4.7 and size.z>22.,"vessel model unmeasured")
	print("Measured boat extents ",size)
	return size+Vector3(.57,0.,.59)

func _clearance(i:int,pose:Transform3D,hull:Vector3)->float:
	# Separating axes for the entire vessel and a conservative 4.94 m wide
	# corridor enclosing every cast, including the maximum fight extension.
	var fore:Vector3=Fishing.DIRECTIONS[i]
	var side:=fore.cross(Y)
	var reach:float=(Fishing.REACH[i]+3.04)*.5
	var q:Vector3=Fishing.EYES[i]+fore*reach
	var distance:=q-pose.origin
	distance.y=.0
	if distance.length_squared()>128.*128.:return 999.
	var along:=Vector3(pose.basis.z.x,.0,pose.basis.z.z).normalized()
	var across:=along.cross(Y)
	var result:=-INF
	for axis:Vector3 in [fore,side,along,across]:
		var projected:=absf(axis.dot(distance))
		projected-=reach*absf(fore.dot(axis))+2.47*absf(side.dot(axis))
		projected-=hull.x*absf(across.dot(axis))+hull.z*absf(along.dot(axis))
		result=maxf(result,projected)
	return result

func _clear_routes()->void:
	var size:=_boat_size()
	for i:int in [1,2]:
		var main:=INF
		var passing:=INF
		for lane:int in 2:
			var path:=vessel.paths[lane]
			var total:=vessel.lengths[lane]
			for j:int in ceili(total)+1:
				var s:=minf(float(j),total)
				var here:=path.sample_baked(s,true)
				if here.distance_squared_to(Fishing.EYES[i])<132.*132.:
					for reverse:bool in [true,false]:
						var pose:=vessel._transform(path,total,s,reverse,s/8.86)
						main=minf(main,_clearance(i,pose,size))
		for j:int in ceili((vessel.lengths[1]+485.)*2.):
			vessel.canoe_s=float(j)*.5
			vessel._distant(.0)
			passing=minf(passing,_clearance(i,vessel.escort.transform,size))
		check(main>8. and passing>2.,"boat crosses fishing area "+str(i))
		print("Seat ",i," minimum separating distances in m. Main ",main," passing ",passing)
		var berth:=2-i
		var pose:=vessel._transform(vessel.paths[0],vessel.lengths[0],.0 if berth==0 else vessel.lengths[0],berth==1,0.)
		var min_angle:=180.
		var standing:=180.
		for x:float in [-size.x,size.x]:
			for z:float in [-size.z,size.z]:
				var toward:Vector3=pose*Vector3(x,1.,z)-Fishing.EYES[i]
				toward.y=.0
				min_angle=minf(min_angle,rad_to_deg(toward.angle_to(Fishing.DIRECTIONS[i])))
				toward+=Fishing.EYES[i]-fishing.stops()[i].pos
				toward.y=.0
				standing=minf(standing,rad_to_deg(toward.angle_to(Fishing.DIRECTIONS[i])))
		print("Nearest edge of moored boat off axis by ",min_angle," degrees sitting / ",standing," standing")
		check(minf(min_angle,standing)>49.5,"berth in horizontal field of view")

func _run()->void:
	district=District.new()
	root.add_child(district)
	root.add_child(host.cam)
	root.add_child(fishing)
	root.add_child(vessel)
	district._pier()
	for j:int in 3:
		var outward:=Z*(1. if j==1 else -1.)
		district.q.box(District.DOCKS[j]-outward*2.1-Y*.31,Vector3(21.,.62,4.2),Color.WHITE,"stone",true)
	district.q.finish()
	vessel.build(host)
	vessel.set_process(false)
	fishing.build(host)
	await process_frame
	await physics_frame
	space=district.get_world_3d().direct_space_state
	for i:int in 3:_cast(i)
	for i:int in [0,1,2]:_stress(i)
	for j:int in [0,1]:
		var p:Vector3=vessel.DOCKS[j]
		_ground(p,"boarding "+str(j))
		check(vessel.hint(p)!="" and fishing.hint(p)=="","boarding access")
	_clear_routes()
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
	_walks()
	print("Angling checks ",tests," failed ",failures)
	actor.queue_free()
	fishing.queue_free()
	vessel.queue_free()
	host.cam.queue_free()
	district.queue_free()
	await process_frame
	quit(1 if failures>0 else 0)
