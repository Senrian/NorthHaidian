extends SceneTree
## --headless --path . --script res://scripts/wall_guide_test.gd
## Can also be called via await preload("res://scripts/wall_guide_test.gd").run(main).
const GUIDE=preload("res://scripts/wall_guide.gd")
const DT:=1./60.
const TOWERS:=[
	Vector3(-4605.92,129.66,-6089.27), Vector3(-4384.68,73.88,-6154.39),
	Vector3(-5401.81,186.37,-7867.17), Vector3(-5618.11,167.14,-7527.26)
]
var failures:=[]
var player:PlayerController

func _initialize()->void:
	if DisplayServer.get_name()!="headless":
		quit(2)
		return
	_start.call_deferred()

func _expect(ok:bool,msg:String)->void:
	if not ok:
		failures.append(msg)
		print("[WallGuide] FAIL ",msg)

func _wait_physics(frames:int)->void:
	for _i in frames:await physics_frame

func _start()->void:
	# Keep only baked collision shapes. Ground collision is created by the same
	# terrain builder as the playable scene. No display or renderer is needed.
	var baked:PackedScene=load("res://assets/streets.scn")
	var scene:=baked.instantiate()
	var colliders:=scene.get_node("Colliders")
	scene.remove_child(colliders)
	scene.free()
	baked=null
	var w:=CampusWorld.new()
	w.add_child(colliders)
	w.north=preload("res://scripts/north_ground.gd").new()
	w.north.build(w)
	root.add_child(w)
	w.set_process(false)
	player=PlayerController.new()
	player.north=w.north
	root.add_child(player)
	await run(self)
	print("[WallGuide] done ",failures)
	quit(0 if failures.is_empty() else 2)

static func _place(p:PlayerController,at:Vector3)->void:
	p.set_view(at,at+Vector3.FORWARD*3.+Vector3.UP*p.EYE_HEIGHT)
	p.test_drive=Vector2.ZERO
	for tick in 25:p._physics_process(DT)

# Test normal walking and sprinting even when headless input is locked to
# test_drive's 5.2 m/s. Use the real controller whenever test_drive is active.
static func _tick(p:PlayerController,g:GUIDE,speed:float)->void:
	if speed==5.2:
		p._physics_process(DT)
		return
	if not p.is_on_floor():p.velocity.y-=p.GRAVITY*DT
	var desired:=g.step(p,DT)*speed
	var k:=1.-exp(-(p.ACCEL_GROUND if p.is_on_floor() else p.ACCEL_AIR)*DT)
	p.velocity.x=lerpf(p.velocity.x,desired.x,k)
	p.velocity.z=lerpf(p.velocity.z,desired.z,k)
	p.move_and_slide()

static func _walk(main,g:GUIDE,i:int,speed:float,start:Vector3)->void:
	var p:PlayerController=main.player
	_place(p,start)
	var title:String=GUIDE.NAMES[i]
	var at:=p.position
	var ok:=g.toggle(p,i%2==1)
	main._expect(ok and g.active and g.destination==title,"start "+title+" at "+str(p.position))
	if not g.active:return
	main._expect(p.position==at,title+" start teleported")
	var target:Vector3=TOWERS[i]
	main._expect(g.path[-1].distance_to(target)<.08,title+" wrong tower")
	var trip:=g.meters_left
	var frames:=0
	var pause_test:=false
	var final_leg:=0
	var max_step:=0.
	while g.active and frames<24000:
		if not pause_test and g.meters_left<trip*.72:
			var saved:=g.leg
			var loc:=p.position
			main._expect(g.toggle(p) and g.paused,title+" pause")
			for tick in 44:_tick(p,g,speed)
			main._expect(g.leg==saved and p.position.distance_to(loc)<.11,title+" hold "+str(p.position-loc))
			main._expect(g.toggle(p) and not g.paused and g.destination==title,title+" resume")
			pause_test=true
		var prev:=g.meters_left
		final_leg=g.leg
		var pos:=p.position
		_tick(p,g,speed)
		max_step=maxf(max_step,pos.distance_to(p.position))
		if g.meters_left>prev+.001:
			main._expect(false,title+" progress reversed")
			break
		frames+=1
	for tick in 32:_tick(p,g,speed)
	var err:=p.position.distance_to(target)
	print("[WallGuide] ",title," speed=",speed," distance=",roundi(trip)," ticks=",frames," error=",snappedf(err,.01)," maxstep=",snappedf(max_step,.01))
	main._expect(not g.active and pause_test and err<.93 and max_step<.48 and p.is_on_floor(),title+" leg "+str(final_leg)+" "+str(p.position)+" expected "+str(target))
	g.cancel()

static func run(main)->void:
	var p:PlayerController=main.player
	var was_enabled:=p.is_physics_processing()
	var was_frozen:=p.frozen
	var was_testing:=p.use_test_drive
	p.set_physics_process(false)
	p.use_test_drive=true
	p.frozen=false
	await main._wait_physics(3)
	var g:GUIDE=p.wall_guide
	if "--entrances" in OS.get_cmdline_user_args():
		_sweep(main,g)
		p.set_physics_process(was_enabled)
		p.frozen=was_frozen
		p.use_test_drive=was_testing
		return
	var speeds:=[p.WALK_SPEED,p.RUN_SPEED,5.2]
	for i in 4:
		var lm:=Landmarks.get_by_id("juyong" if i<2 else "badaling")
		for v:float in speeds:
			await main._wait_physics(1)
			_walk(main,g,i,v,lm.view)
		var frame:=g._gate(p.north,GUIDE.GATES[i/2])
		_walk(main,g,i,p.WALK_SPEED,g._ground(p.north,frame,0.,-32.))
	_place(p,Landmarks.get_by_id("badaling").view)
	main._expect(g.toggle(p),"start control tests")
	for i in 770:p._physics_process(DT)
	var title:=g.destination
	p.frozen=true
	var loc:=p.position
	for i in 28:p._physics_process(DT)
	main._expect(g.active and p.position==loc,"freeze and resume")
	p.frozen=false
	p.test_drive=Vector2(1.,0.)
	p._physics_process(DT)
	main._expect(not g.active,"manual takeover")
	p.test_drive=Vector2.ZERO
	main._expect(g.toggle(p) and g.destination==title,"rejoin")
	g.toggle(p)
	p.test_drive=Vector2(0.,-1.)
	p._physics_process(DT)
	main._expect(not g.active,"manual takeover while paused")
	_place(p,Landmarks.get_by_id("juyong").view)
	g.toggle(p)
	_place(p,Landmarks.get_by_id("badaling").view)
	main._expect(not g.active,"landmark jump")
	main._expect(g.toggle(p),"start before flying")
	p.toggle_flight()
	main._expect(not g.active and not g.toggle(p),"flying cancels guidance")
	p.toggle_flight()
	_place(p,Landmarks.get_by_id("juyong").view)
	main._expect(g.toggle(p),"start stall case")
	for tick in 168:g.step(p,DT)
	main._expect(not g.active,"blocked route releases control")
	_place(p,Landmarks.LIST[0].view)
	main._expect(not g.toggle(p),"normal hiking unaffected")
	p.test_drive=Vector2.ZERO
	p.frozen=was_frozen
	p.use_test_drive=was_testing
	p.set_physics_process(was_enabled)

# Optional wider sweep of actual roadside starts, corners, stairs and manual
# deck approaches. Stop after clearing the portal so this stays a short test.
static func _check_entrance(main,g:GUIDE,pos:Vector3,alt:bool,where:String)->void:
	var p:PlayerController=main.player
	_place(p,pos)
	var ok:=g.toggle(p,alt)
	main._expect(ok,"not accepted "+where+" "+str(p.position))
	if not ok:return
	var entry:=g._ridges[GUIDE.NAMES.find(g.destination)][0]
	var entered:=false
	var at:=Vector3.ZERO
	for tick in 1550:
		if not g.active:break
		at=g.path[g.leg]
		if p.position.distance_to(entry)<.81:
			entered=true
			break
		p._physics_process(DT)
	main._expect(entered,where+" blocked "+str(p.position)+" aiming "+str(at))
	g.cancel()

static func _sweep(main,g:GUIDE)->void:
	var p:PlayerController=main.player
	for gate in 2:
		var q:int=GUIDE.GATES[gate]
		var xf:=g._gate(p.north,q)
		for j in [-47,-34,-27,-19,-10,0,10,19,27,34,47]:
			for offset:float in [-6.,0.,6.]:
				_check_entrance(main,g,p.north.location(q+j,offset),j<0,"road %d %d %d"%[q,j,offset])
		for s:float in [-1.,1.]:
			var a:=g._ground(p.north,xf,-s*GUIDE.STAIR_X,s*GUIDE.FOOT_Z)
			var b:=xf*Vector3(-s*GUIDE.STAIR_X,GUIDE.DECK_Y,s*GUIDE.LANDING_Z)
			for step:float in [0.,.36,.92,1.]:
				var at:=a.lerp(b,step)+xf.basis.x*1.18+Vector3.UP*.1
				_check_entrance(main,g,at,s<0.,"stair %d %d %.2f"%[q,s,step])
			for x:float in [-12.,0.,12.]:
				_check_entrance(main,g,xf*Vector3(x,GUIDE.DECK_Y,4.81*s),x<0.,"deck %d %d %d"%[q,s,x])
		print("[WallGuide] swept ",q)

