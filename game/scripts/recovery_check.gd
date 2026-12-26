extends RefCounted
## Off-screen regression of the real exported window and gameplay state.
## No desktop capture, real keyboard input, or live album/save files involved.
const Routes=preload("res://scripts/routes.gd")
const RUNS:=["slope","lens","ferry","still","cook","brook","rest","garden","day","night","river","station","tour","crest","forest","reading","goose","village"]
var m
var h
var p
var guard
var timeout:=2.65
var begin:int
var scans:=0
var synthetic:=0
var peak:=0


func _key(v:int,ctrl:=false)->InputEventKey:
	var e:=InputEventKey.new()
	e.pressed=true
	e.keycode=v
	e.ctrl_pressed=ctrl
	return e

func _sample(name:String,keep:=false)->void:
	await RenderingServer.frame_post_draw
	var cam:Camera3D=m.get_viewport().get_camera_3d()
	m._expect(cam==p.camera and cam.current and cam.global_transform.is_finite(),"camera "+name)
	if not cam:return
	var im:Image=m.get_viewport().get_texture().get_image()
	m._expect(im and not im.is_empty(),"readback "+name)
	if not im or im.is_empty():return
	if keep:im.save_png(m._shot_dir.path_join(name+".png"))
	im.resize(64,36,Image.INTERPOLATE_BILINEAR)
	var lo:=2.
	var hi:=-1.
	for y in 36:
		for x in 64:
			var light:=im.get_pixel(x,y).get_luminance()
			lo=minf(light,lo)
			hi=maxf(light,hi)
	scans+=1
	peak=maxi(peak,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576)
	m._expect(lo<.91 and hi-lo>.036,"flat "+name)
	print("[RoamRun] ",name," sec ",snappedf((Time.get_ticks_msec()-begin)/1000.,.01)," image ",snappedf(lo,.001),"..",snappedf(hi,.001)," checks ",guard._probe_count," rebuilds ",guard.rebuilt," fps ",Engine.get_frames_per_second())

func _return_focus()->void:
	if guard.inactive:guard.regained()
	if guard.active:guard.resume()
	Engine.max_fps=24
	m.hud.set_mouse_captured(true)

func _lost_and_back(minimize:bool)->void:
	guard.lost()
	m._expect(guard.active and m.get_tree().paused,"auto-pause")
	if minimize:
		var screen:Window=m.get_window()
		screen.mode=Window.MODE_MINIMIZED
		await m.get_tree().create_timer(.38,true).timeout
		screen.mode=Window.MODE_WINDOWED
		screen.position=Vector2i(-6900,-4000)
		await m._wait_frames(4)
	else:await m._wait_frames(2)
	guard.regained()
	_return_focus()
	await m._wait_frames(5)
	m._expect(not guard.active and not m.get_tree().paused,"resume")

func _inject(blank:bool)->void:
	# Two controlled failures exercise the plumbing without invalidating a GPU.
	# Use the same detection and recovery code as a live post-restore check.
	var count:int=guard.rebuilt
	var seated:bool=h.seated
	var aboard:bool=h.ferry.passage
	var album:bool=h.lens.active
	var eye:Transform3D=p.camera.global_transform
	var here:Vector3=p.global_position
	var mobile:bool=p.guided or p.riding or aboard
	var mode:String=h.modal
	# An independent first fault and then a second fault in the same
	# cooldown window. Exercise both the regular and lightweight path twice.
	guard._last_intervention=Time.get_ticks_msec()-(4200 if blank else 23400)
	guard._verify_in=-1.
	var previous:bool=guard.compact
	if blank:
		var pale:=Image.create(64,36,false,Image.FORMAT_RGB8)
		pale.fill(Color.WHITE)
		guard._white_reads=0
		guard._measure(pale)
		guard._measure(pale)
		m._expect(not guard._pending_rebuild,"reject transient white")
		guard._measure(pale)
		m._expect(guard._pending_rebuild,"detect 3 whites")
	else:
		var stack:Array[ScriptBacktrace]=[]
		for i in 4:
			guard.surface._log_error("simulation","",-1,"VK_ERROR_SURFACE_LOST_KHR","",false,0,stack)
	synthetic+=1
	for i in 28:
		await m.get_tree().process_frame
		if guard.rebuilt==count+1 and guard._ticks_left==0 and guard.watch==0:break
	m._expect(guard.rebuilt==count+1,"coalesce errors")
	if blank:m._expect(guard.compact,"followup enters lightweight mode")
	m._expect(h.seated==seated and h.ferry.passage==aboard and h.lens.active==album and mode==h.modal,"kept view")
	m._expect(mobile or p.global_position.distance_to(here)<.189,"kept position")
	m._expect(mobile or p.camera.global_position.distance_to(eye.origin)<.256,"kept eye")
	m._expect(p.camera.current and guard._ticks_left==0,"camera after refresh")
	print("[Probe] injected ","bright" if blank else "surface"," scene ",h.modal," seat ",seated," boat ",aboard," lens ",album," compact ",guard.compact)
	_return_focus()
	if previous!=guard.compact:
		await m._wait_frames(6)
		guard._swap_quality()
	await m._wait_frames(5)

func _verify_cooldown()->void:
	# A healthy frame after the rate limit should cancel the retry, but
	# the same three bright frames must still be actionable after the delay.
	var before:int=guard._probe_count
	var count:int=guard.rebuilt
	guard._fault_count=3
	guard._last_intervention=Time.get_ticks_msec()-20800
	guard._pending_rebuild=true
	await m._wait_frames(3)
	m._expect(guard.rebuilt==count and guard._verify_in>0.,"bounded display refresh")
	for j in 96:
		if guard._probe_count>before:break
		await m.get_tree().process_frame
	m._expect(guard._probe_count>before and guard.rebuilt==count and not guard._pending_rebuild,"check after cooldown")
	print("[Probe] cooldown complete ",guard._probe_count-before," renewed samples")

func _setup(i:int)->void:
	h.reset()
	p.test_drive=Vector2.ZERO
	p.test_boost=false
	var key:String=RUNS[i]
	match key:
		"slope":
			Routes.arrive(h,0)
			await m._wait_physics(14)
			m._expect(p.begin_hike(m.world.map_data.trails,0),"hike")
		"lens":
			h.lens.frame_stop(0)
			await m._wait_physics(40)
			h.lens.open(23.)
			m._expect(h.lens.active,"viewfinder")
		"ferry","still":
			Routes.arrive(h,1)
			await m._wait_physics(18)
			h._last_tick=-1
			h.interact()
			m._expect(h.ferry.passage,"board")
			if key=="still":
				h.ferry.distance=h.ferry.maximum*.304
				h.ferry.at_anchor=true
				m.daylight.render_hour(18.6)
		"cook":h.stop_at("wok_house")
		"brook":
			h.lens.frame_stop(6)
			await m._wait_physics(18)
			h._last_tick=-1
			h.interact()
			m._expect(h.seated,"spring")
		"rest":
			h.stop_at("farm_house")
			p.set_view(Vector3(-935.,0.,-2148.)+Vector3(-3.354,.345,.014),h.actions["farm_seat"].point)
			await m._wait_physics(20)
			h._last_tick=-1
			h.interact()
			m._expect(h.seated and h.zone_at(p.camera.global_position)=="farm_room","seat at west window")
		"garden":
			h.stop_at("yard_build")
			await m._wait_physics(12)
			h.yard.editor.start()
		"day":
			Routes.arrive(h,2)
			m.daylight.toggle()
		"night":h.lens.frame_stop(7)
		"river":
			Routes.arrive(h,6)
			m.daylight.set_weather(3)
			m.daylight.render_hour(17.45)
		"station":
			m._focus_landmark(59,false,true)
			m.daylight.go_preset(2)
		"tour":
			Routes.arrive(h,7)
			await m._wait_physics(24)
			p.test_boost=true
			p.toggle_bike()
			m._expect(p.begin_tour(),"tour")
			m.daylight.start_journey()
		"crest":Routes.arrive(h,8)
		"forest":
			Routes.arrive(h,5)
			await m._wait_physics(103)
			h._last_tick=-1
			if h.choose()=="squirrel_watch":h.interact()
		"reading":
			h.stop_at("campus_library")
			m.daylight.set_weather(3)
			m.daylight.go_preset(2)
		"goose":Routes.arrive(h,4)
		"village":
			h.stop_at("farm_house")
			m.daylight.go_preset(1)
			h.guide(1)
	await m._wait_frames(8)
	m.hud.set_mouse_captured(true)

func run(app)->void:
	m=app
	h=m.life
	p=m.player
	guard=m.window_guard
	var window:Window=m.get_window()
	window.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	window.content_scale_size=Vector2i(1600,900)
	m._input_ready=true
	p.use_test_drive=true
	for v in OS.get_cmdline_user_args():
		if v.begins_with("--interval="):timeout=clampf(v.trim_prefix("--interval=").to_float(),1.4,120.)
	DirAccess.make_dir_recursive_absolute(m._shot_dir)
	_return_focus()
	var air=h.get_node("BankAir")
	var creek=h.get_node("Creek")
	m._expect(not h.acoustics.silent and m.ambience.tracks.size()==3 and h.acoustics.bank.size()==13,"soundscape")
	m._expect(air.calls.size()==8 and air.sources.size()==3 and h.ferry.rustle.size()==4,"shore sounds")
	m._expect(creek.sound.size()==3 and creek.sprays.size()==4,"spring sounds")
	for key in h.acoustics.NAMES:m._expect(AudioServer.get_bus_index(key)>0,"bus "+key)
	begin=Time.get_ticks_msec()
	for i in RUNS.size():
		_return_focus()
		var name:String=RUNS[i]
		await _setup(i)
		var t0:=Time.get_ticks_msec()
		var next_skip:=t0+7600
		var cycle:=0
		var frozen:bool=p.frozen
		await _lost_and_back(i%4==1)
		guard.toggle()
		await m._wait_frames(7)
		_return_focus()
		m._expect(frozen==p.frozen,"frozen "+name)
		if i in [1,2,5,6]:
			await _inject(i in [2,6])
		if i==10:await _verify_cooldown()
		await _sample(name+"_in",i in [0,1,2,5,6,9,12,14,17])
		while Time.get_ticks_msec()-t0<timeout*1000.:
			await m.get_tree().process_frame
			if guard.inactive or guard.active:_return_focus()
			if Time.get_ticks_msec()<next_skip:continue
			next_skip+=9500
			if cycle%4==0 and i not in [1,6,7,17]:
				m._set_bigmap(true)
				await m._wait_frames(5)
				m._set_bigmap(false)
				m.hud.set_mouse_captured(true)
			elif cycle%4==1:
				await _lost_and_back(false)
			elif cycle%4==2:
				guard.toggle()
				await m._wait_frames(7)
				_return_focus()
			elif i==1:
				h.lens.iris=(h.lens.iris+1)%3
				h.lens.focal=lerpf(11.,41.,sin(cycle*.36)*.5+.5)
			elif i not in [6,7,9]:m.daylight.render_hour(14.35+3.2*sin(1.12*i+.43*cycle))
			await m._wait_frames(6)
			await _sample(name+"_"+str(cycle))
			cycle+=1
		if i==2:
			m._expect(h.ferry.passage and h.ferry.distance>.22,"crossing advanced")
			h.ferry._finish()
		if i==12:m._expect(p.riding and p.touring,"tour still active")
		await m._wait_frames(6)
		await _sample(name+"_out")
		if i==5:
			m._expect(creek.sounding and creek.sound[0].playing,"spring playback")
			m.ambience.muted=true
			await m._wait_frames(8)
			m._expect(AudioServer.is_bus_mute(AudioServer.get_bus_index("Exterior")),"mute")
			m.ambience.muted=false
			await m._wait_frames(6)
			m._expect(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Exterior")),"unmute")
		if i==6:
			m._expect(h.acoustics.zone_id=="farm_room" and h.acoustics.indoor>.52,"room sound")
		if i==9 and timeout>15.:
			m._expect(air.last_voice>=0 and air.where==0,"night chorus")
		if i in [2,5,6,9]:
			print("[SoundCheck] ",name," strokes ",h.ferry.count," spring ",creek.sounding," indoor ",snappedf(h.acoustics.indoor,.01)," frog ",air.last_voice," exterior ",AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index("Exterior"),0))
		h.reset()
	m._expect(synthetic==4 and guard.rebuilt>=4 and guard._probe_count>5,"probe count")
	guard._input(_key(KEY_ESCAPE))
	await m._wait_frames(2)
	m._expect(guard.active,"pause")
	if m.failures.is_empty():
		print("[RoamRun] done ",scans," frames ",guard.switches," switches ",guard.restores," restores ",guard.rebuilt," rebuilds (",synthetic," injected) peak VRAM ",peak," MiB")
		guard._input(_key(KEY_Q,true))
	else:
		print("[RoamRun] failed ",m.failures)
		m.get_tree().quit(3)
