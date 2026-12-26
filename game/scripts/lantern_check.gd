extends RefCounted
## Test the same rack, hand, lights, collisions and interaction controller
## used in play. Add --lantern-scenes for stills at the rack and on the trail.
var m
var h
var p:PlayerController
var light
var room:Vector3
var scenes:=false
const RACK:=Vector3(1.516,.046,4.356)
const PATH:=Vector3(1.52,.043,6.123)
const UP:=Vector3.UP

func run(app)->void:
	m=app
	h=m.life
	p=m.player
	room=h.yard.kitchen.global_position
	light=h.get_node_or_null("WalkingLantern")
	if not light:
		m._expect(false,"lantern not installed")
		return
	scenes=OS.get_cmdline_user_args().has("--lantern-scenes")
	if scenes:
		DirAccess.make_dir_recursive_absolute(m._shot_dir)
		m.hud.set_clean_mode(true)
	m._input_ready=true
	p.frozen=false
	p.use_test_drive=true
	p.test_drive=Vector2.ZERO
	await _run()
	p.test_drive=Vector2.ZERO
	p.frozen=false
	m._input_ready=false
	print("[Lantern] QA failures ",m.failures)

func _wait(time:float)->void:
	await m.get_tree().create_timer(time).timeout

func _until(condition:Callable,time:float,title:String)->bool:
	var expiry:SceneTreeTimer=m.get_tree().create_timer(time)
	while not condition.call() and expiry.time_left>.0:
		await m.get_tree().process_frame
	var reached:bool=condition.call()
	m._expect(reached,"lantern "+title)
	return reached

func _press()->bool:
	var id:String=h.choose()
	print("[Lantern] use ",id," feet ",p.global_position-room)
	m._expect(id==light.KEY and p.is_on_floor(),"select lantern")
	if id!=light.KEY:return false
	h._last_tick=-1
	return h.interact()

func _on()->bool:
	return light.lamp.visible and light.hand.visible and light.sleeve.visible and light.pool.visible and light.pool.light_energy>2. and light._draw>.99

func _off()->bool:
	return not light.lamp.visible and not light.hand.visible and not light.pool.visible and light.pool.light_energy==.0

func _frame(tag:String)->bool:
	return scenes and (m._shot_only.is_empty() or tag in m._shot_only)

func _still(tag:String,eye:Vector3,look:Vector3,fov:float,delay:=.211)->void:
	if not _frame(tag):return
	p.frozen=true
	p.place_free(eye,look,fov)
	p.reset_physics_interpolation()
	await _wait(delay)
	await m._capture(tag)
	p.frozen=false

func _run()->void:
	m.daylight.go_preset(0)
	p.set_view(room+Vector3(0.,.048,4.693),h.actions.wok_door.point)
	await _wait(.451)
	m._expect(h.choose()=="wok_door","rack never blocks door")
	m._expect(light.glass!=null and light.wood!=null,"lantern scan materials")
	if not await _until(func():return not light._lit and not light.pool.visible,2.1,"daylight"):return
	await _still("lantern_day",room+Vector3(1.957,1.64,4.168),room+Vector3(1.469,1.361,3.032),42.)
	m.daylight.go_preset(2)
	if not await _until(func():return light.flame.visible and light._dark>.97,2.45,"automatic candle"):return
	await _still("lantern_hook",room+Vector3(1.921,1.468,3.952),room+Vector3(1.492,1.335,3.098),39.)
	p.set_view(room+RACK,h.actions[light.KEY].point)
	await _wait(.353)
	if not _press():return
	if not await _until(func():return light.owned and light._transfer==0 and _on(),2.5,"pickup"):return
	p._look_from(p.camera.global_position,room+Vector3(PATH.x,.753,8.94),p.BASE_FOV)
	p.test_drive=Vector2(0.,1.)
	var timer:SceneTreeTimer=m.get_tree().create_timer(2.1,true,true)
	while p.global_position.z-room.z<PATH.z-.451 and timer.time_left>.0:
		await m.get_tree().physics_frame
	p.test_drive=Vector2.ZERO
	await _wait(.451)
	m._expect(p.is_on_floor() and absf(p.global_position.z-room.z-PATH.z)<.41,"carry across courtyard")
	m._expect(_on() and light._angle.is_finite() and light.pool.global_transform.is_finite(),"lantern carried")
	print("[Lantern] walked ",p.global_position-room," light ",light.pool.light_energy," deflection ",light._angle)
	if _frame("lantern_yard"):await m._capture("lantern_yard")
	light.toggle()
	if not await _until(_off,1.6,"stow"):return
	m._expect(light.owned and not light.raised,"stowed lantern retained")
	light.toggle()
	if not await _until(_on,1.6,"draw"):return
	var eye:=p.camera.global_position
	h.sit(eye,eye+Vector3(.13,-.3,1.))
	await _wait(.25)
	m._expect(light.suspended and _off(),"seated camera hands free")
	h.stand()
	if not await _until(_on,1.71,"resume after camera"):return
	p.set_view(room+Vector3(.0,.162,-.797),h.actions.wok_stove.point)
	await _wait(.32)
	m._expect(light.suspended and _off() and h.choose()=="wok_stove","free both hands in kitchen")
	p.set_view(room+PATH,room+Vector3(1.521,.978,10.46))
	if not await _until(_on,1.71,"resume outdoors"):return
	if p.bike:
		p.toggle_bike()
		await _wait(.286)
		m._expect(p.riding and light.suspended and _off(),"bike has its own headlight")
		if p.riding:p.toggle_bike()
		if not await _until(_on,1.76,"resume after bike"):return
	await _still("lantern_pier",Vector3(-926.424,1.788,-2116.928),Vector3(-925.72,.854,-2112.326),60.,.726)
	await _still("lantern_trail",Vector3(-1250.275,10.85145,84.47235),Vector3(-1252.749,10.005,82.5099),61.,1.64)
	await _still("lantern_ridge",Vector3(-1235.724,18.24404,-6.582704),Vector3(-1238.82,17.33,-7.103223),61.,1.62)
	p.set_view(room+RACK,h.actions[light.KEY].point)
	await _wait(.41)
	if not _press():return
	if not await _until(func():return not light.owned and light._transfer==0,2.1,"return"):return
	m._expect(not light.pool.visible and light.lamp.global_position.distance_to(light.home)<.011,"back on hook")
	m.daylight.go_preset(0)
	await _until(func():return not light._lit and not light.ambient.visible,2.3,"daybreak")
	# The trail shots unload kitchen meshes. Drain any resumed background
	# requests before the test process exits.
	if scenes:await _until(func():return h.yard.kitchen._all_ready,12.,"streamed kitchen after walk")
